import 'dart:convert';
import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../l10n/app_strings.dart';
import '../models/alert_model.dart';
import '../models/route_model.dart';
import '../models/user_model.dart';
import '../services/api_service.dart';
import '../services/socket_service.dart';

class OfflineScheduleImage {
  final String id;
  final String label;
  final String filePath;
  final DateTime savedAt;

  OfflineScheduleImage({
    required this.id,
    required this.label,
    required this.filePath,
    required this.savedAt,
  });

  factory OfflineScheduleImage.fromJson(Map<String, dynamic> json) {
    return OfflineScheduleImage(
      id: (json['id'] ?? '').toString(),
      label: (json['label'] ?? '').toString(),
      filePath: (json['filePath'] ?? '').toString(),
      savedAt: DateTime.tryParse((json['savedAt'] ?? '').toString()) ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'filePath': filePath,
        'savedAt': savedAt.toIso8601String(),
      };
}

class AppState extends ChangeNotifier {
  static const String defaultBaseUrl = 'http://10.0.2.2:5000';
  static const String _prefBaseUrl = 'backend_url';
  static const String _prefLang = 'app_language';
  static const String _prefOfflineImages = 'offline_schedule_images';
  static const String _prefSavedRoutes = 'saved_routes';

  final ApiService api = ApiService(baseUrl: defaultBaseUrl);
  final SocketService socket = SocketService();

  String _baseUrl = defaultBaseUrl;
  String _language = 'en';
  UserModel? _user;
  List<RouteModel> _routes = [];
  List<AlertModel> _alerts = [];
  List<OfflineScheduleImage> _offlineImages = [];
  List<String> _savedRoutes = [];
  final Map<String, Map<String, dynamic>> _liveBuses = {};

  bool _isLoading = false;
  bool _isOffline = false;
  String? _errorMessage;

  String get baseUrl => _baseUrl;
  String get language => _language;
  bool get isUrdu => _language == 'ur';
  TextDirection get textDirection =>
      isUrdu ? TextDirection.rtl : TextDirection.ltr;
  UserModel? get user => _user;
  bool get isLoggedIn => _user != null;
  bool get isAdmin => _user?.role == 'admin';
  List<RouteModel> get routes => _routes;
  List<AlertModel> get alerts => _alerts;
  List<OfflineScheduleImage> get offlineImages => _offlineImages;
  List<String> get savedRoutes =>
      _savedRoutes.isNotEmpty ? _savedRoutes : (_user?.savedRoutes ?? []);
  Map<String, Map<String, dynamic>> get liveBuses => _liveBuses;
  bool get isLoading => _isLoading;
  bool get isOffline => _isOffline;
  String? get errorMessage => _errorMessage;

  String tr(String key) => AppStrings.tr(_language, key);

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _baseUrl = prefs.getString(_prefBaseUrl) ?? defaultBaseUrl;
    _language = prefs.getString(_prefLang) ?? 'en';
    _savedRoutes = prefs.getStringList(_prefSavedRoutes) ?? [];
    final rawImages = prefs.getString(_prefOfflineImages);
    if (rawImages != null && rawImages.isNotEmpty) {
      final decoded = jsonDecode(rawImages) as List<dynamic>;
      _offlineImages = decoded
          .map((e) => OfflineScheduleImage.fromJson(Map<String, dynamic>.from(e)))
          .where((img) => File(img.filePath).existsSync())
          .toList();
    }
    api.baseUrl = _baseUrl;
    notifyListeners();
  }

  bool isRouteSaved(String routeNumber) => savedRoutes.contains(routeNumber);

  Future<void> toggleSavedRoute(String routeNumber) async {
    final current = List<String>.from(savedRoutes);
    if (current.contains(routeNumber)) {
      current.remove(routeNumber);
    } else {
      current.add(routeNumber);
    }
    _savedRoutes = current;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_prefSavedRoutes, current);
    notifyListeners();
  }

  Future<void> addOfflineScheduleImage(String sourcePath, String label) async {
    final dir = await getApplicationDocumentsDirectory();
    final id = DateTime.now().millisecondsSinceEpoch.toString();
    final ext = sourcePath.contains('.') ? sourcePath.split('.').last : 'jpg';
    final destPath = '${dir.path}/schedule_$id.$ext';
    await File(sourcePath).copy(destPath);

    final entry = OfflineScheduleImage(
      id: id,
      label: label.trim().isEmpty ? 'Bus Schedule $id' : label.trim(),
      filePath: destPath,
      savedAt: DateTime.now(),
    );
    _offlineImages.insert(0, entry);
    await _persistOfflineImages();
    notifyListeners();
  }

  Future<void> deleteOfflineScheduleImage(String id) async {
    final idx = _offlineImages.indexWhere((e) => e.id == id);
    if (idx != -1) {
      final file = File(_offlineImages[idx].filePath);
      if (file.existsSync()) {
        await file.delete();
      }
      _offlineImages.removeAt(idx);
      await _persistOfflineImages();
      notifyListeners();
    }
  }

  Future<void> _persistOfflineImages() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _prefOfflineImages,
      jsonEncode(_offlineImages.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> setBaseUrl(String newUrl) async {
    final cleaned = newUrl.trim().replaceAll(RegExp(r'/+$'), '');
    if (cleaned.isEmpty) return;
    _baseUrl = cleaned;
    api.baseUrl = cleaned;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefBaseUrl, cleaned);
    if (_user != null) {
      _connectSocket();
      await refreshData();
    }
    notifyListeners();
  }

  Future<void> setLanguage(String lang) async {
    if (lang != 'en' && lang != 'ur') return;
    _language = lang;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefLang, lang);
    notifyListeners();
  }

  Future<void> toggleLanguage() async {
    await setLanguage(_language == 'en' ? 'ur' : 'en');
  }

  Future<bool> login(String uniId, String password) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await api.login(uniId, password);
      _user = result.user;
      if (_savedRoutes.isEmpty && result.user.savedRoutes.isNotEmpty) {
        _savedRoutes = List<String>.from(result.user.savedRoutes);
      }
      _isOffline = false;
      _connectSocket();
      await refreshData();
      _isLoading = false;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _errorMessage = tr('offlineSub');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  void _connectSocket() {
    socket.connect(
      baseUrl: _baseUrl,
      onAlertsUpdated: (data) {
        if (data is Map && data['alerts'] is List) {
          _alerts = (data['alerts'] as List)
              .map((e) => AlertModel.fromJson(Map<String, dynamic>.from(e)))
              .toList();
          notifyListeners();
        } else {
          refreshAlerts();
        }
      },
      onBusLocation: (data) {
        final key = (data['routeNumber'] ?? data['routeId'] ?? '').toString();
        if (key.isNotEmpty) {
          _liveBuses[key] = data;
          notifyListeners();
        }
      },
      onBusOffline: (data) {
        final key = (data['routeNumber'] ?? data['routeId'] ?? '').toString();
        _liveBuses.remove(key);
        notifyListeners();
      },
      onActiveTrips: (trips) {
        for (final item in trips) {
          if (item is Map) {
            final map = Map<String, dynamic>.from(item);
            final key = (map['routeNumber'] ?? map['routeId'] ?? '').toString();
            if (key.isNotEmpty) {
              _liveBuses[key] = map;
            }
          }
        }
        notifyListeners();
      },
    );
  }

  Future<void> refreshData() async {
    try {
      final results = await Future.wait([
        api.getRoutes(),
        api.getAlerts(),
      ]);
      _routes = results[0] as List<RouteModel>;
      _alerts = results[1] as List<AlertModel>;
      _isOffline = false;
    } catch (_) {
      _isOffline = true;
    }
    notifyListeners();
  }

  Future<void> refreshAlerts() async {
    try {
      _alerts = await api.getAlerts();
      _isOffline = false;
      notifyListeners();
    } catch (_) {
      _isOffline = true;
      notifyListeners();
    }
  }

  void logout() {
    socket.disconnect();
    api.token = null;
    _user = null;
    _liveBuses.clear();
    _errorMessage = null;
    notifyListeners();
  }
}
