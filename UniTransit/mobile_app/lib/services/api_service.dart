import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/alert_model.dart';
import '../models/route_model.dart';
import '../models/user_model.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;

  ApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

class ApiService {
  String baseUrl;
  String? token;

  ApiService({this.baseUrl = 'http://10.0.2.2:5000', this.token});

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        if (token != null && token!.isNotEmpty) 'Authorization': 'Bearer $token',
      };

  Future<({String token, UserModel user})> login(
    String uniId,
    String password,
  ) async {
    final uri = Uri.parse('$baseUrl/api/auth/login');
    final response = await http
        .post(
          uri,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'uniId': uniId.trim(), 'password': password}),
        )
        .timeout(const Duration(seconds: 8));

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode != 200) {
      throw ApiException(
        (data['message'] ?? 'Login failed').toString(),
        statusCode: response.statusCode,
      );
    }

    final authToken = (data['token'] ?? '').toString();
    final user = UserModel.fromJson(data['user'] as Map<String, dynamic>);
    token = authToken;
    return (token: authToken, user: user);
  }

  Future<List<RouteModel>> getRoutes() async {
    final uri = Uri.parse('$baseUrl/api/routes');
    final response =
        await http.get(uri, headers: _headers).timeout(const Duration(seconds: 8));

    if (response.statusCode != 200) {
      throw ApiException('Failed to load routes', statusCode: response.statusCode);
    }

    final list = jsonDecode(response.body) as List<dynamic>;
    return list
        .map((e) => RouteModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<Map<String, dynamic>> searchRoutes({
    String from = '',
    String to = '',
  }) async {
    final uri = Uri.parse('$baseUrl/api/routes/search').replace(
      queryParameters: {'from': from, 'to': to},
    );
    final response =
        await http.get(uri, headers: _headers).timeout(const Duration(seconds: 8));

    if (response.statusCode != 200) {
      throw ApiException('Route search failed', statusCode: response.statusCode);
    }

    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  Future<List<AlertModel>> getAlerts() async {
    final uri = Uri.parse('$baseUrl/api/alerts');
    final response =
        await http.get(uri, headers: _headers).timeout(const Duration(seconds: 8));

    if (response.statusCode != 200) {
      throw ApiException('Failed to load alerts', statusCode: response.statusCode);
    }

    final list = jsonDecode(response.body) as List<dynamic>;
    return list
        .map((e) => AlertModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<AlertModel> createAlert({
    required String routeNumber,
    required String type,
    required String title,
    String subtitle = '',
    String reason = '',
    String originalTime = '',
    String newTime = '',
    String nextBus = '',
  }) async {
    final uri = Uri.parse('$baseUrl/api/alerts');
    final response = await http
        .post(
          uri,
          headers: _headers,
          body: jsonEncode({
            'routeNumber': routeNumber,
            'type': type,
            'title': title,
            'subtitle': subtitle,
            'reason': reason,
            'originalTime': originalTime,
            'newTime': newTime,
            'nextBus': nextBus,
          }),
        )
        .timeout(const Duration(seconds: 8));

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode != 201) {
      throw ApiException(
        (data['message'] ?? 'Failed to create alert').toString(),
        statusCode: response.statusCode,
      );
    }
    return AlertModel.fromJson(data);
  }

  Future<void> deleteAlert(String id) async {
    final uri = Uri.parse('$baseUrl/api/alerts/$id');
    final response = await http
        .delete(uri, headers: _headers)
        .timeout(const Duration(seconds: 8));

    if (response.statusCode != 200) {
      throw ApiException('Failed to delete alert', statusCode: response.statusCode);
    }
  }

  Future<RouteModel> createRoute({
    required String routeNumber,
    required String name,
    required List<String> timings,
    required List<Map<String, dynamic>> stops,
    Map<String, dynamic>? transferConnection,
  }) async {
    final uri = Uri.parse('$baseUrl/api/routes');
    final response = await http
        .post(
          uri,
          headers: _headers,
          body: jsonEncode({
            'routeNumber': routeNumber,
            'name': name,
            'timings': timings,
            'stops': stops,
            if (transferConnection != null)
              'transferConnection': transferConnection,
          }),
        )
        .timeout(const Duration(seconds: 8));

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode != 201) {
      throw ApiException(
        (data['message'] ?? 'Failed to create route').toString(),
        statusCode: response.statusCode,
      );
    }
    return RouteModel.fromJson(data);
  }
}
