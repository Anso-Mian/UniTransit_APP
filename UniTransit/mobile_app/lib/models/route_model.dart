class StopModel {
  final String name;
  final double lat;
  final double lng;
  final String arrivalTime;

  StopModel({
    required this.name,
    required this.lat,
    required this.lng,
    required this.arrivalTime,
  });

  factory StopModel.fromJson(Map<String, dynamic> json) {
    return StopModel(
      name: (json['name'] ?? '').toString(),
      lat: (json['lat'] as num?)?.toDouble() ?? 0.0,
      lng: (json['lng'] as num?)?.toDouble() ?? 0.0,
      arrivalTime: (json['arrivalTime'] ?? '').toString(),
    );
  }
}

class TransferConnectionModel {
  final bool available;
  final String serviceName;
  final String transferStop;
  final String destination;
  final String note;

  TransferConnectionModel({
    required this.available,
    required this.serviceName,
    required this.transferStop,
    required this.destination,
    required this.note,
  });

  factory TransferConnectionModel.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return TransferConnectionModel(
        available: false,
        serviceName: '',
        transferStop: '',
        destination: '',
        note: '',
      );
    }
    return TransferConnectionModel(
      available: json['available'] == true,
      serviceName: (json['serviceName'] ?? '').toString(),
      transferStop: (json['transferStop'] ?? '').toString(),
      destination: (json['destination'] ?? '').toString(),
      note: (json['note'] ?? '').toString(),
    );
  }
}

class RouteModel {
  final String id;
  final String routeNumber;
  final String name;
  final List<String> timings;
  final List<StopModel> stops;
  final TransferConnectionModel transferConnection;

  RouteModel({
    required this.id,
    required this.routeNumber,
    required this.name,
    required this.timings,
    required this.stops,
    required this.transferConnection,
  });

  factory RouteModel.fromJson(Map<String, dynamic> json) {
    return RouteModel(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      routeNumber: (json['routeNumber'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      timings: (json['timings'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      stops: (json['stops'] as List<dynamic>?)
              ?.map((e) => StopModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      transferConnection: TransferConnectionModel.fromJson(
        json['transferConnection'] as Map<String, dynamic>?,
      ),
    );
  }
}
