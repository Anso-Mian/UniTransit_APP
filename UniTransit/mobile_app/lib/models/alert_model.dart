class AlertModel {
  final String id;
  final String routeNumber;
  final String type; // 'delay' | 'cancellation'
  final String title;
  final String subtitle;
  final String reason;
  final String originalTime;
  final String newTime;
  final String nextBus;
  final DateTime createdAt;

  AlertModel({
    required this.id,
    required this.routeNumber,
    required this.type,
    required this.title,
    required this.subtitle,
    required this.reason,
    required this.originalTime,
    required this.newTime,
    required this.nextBus,
    required this.createdAt,
  });

  factory AlertModel.fromJson(Map<String, dynamic> json) {
    return AlertModel(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      routeNumber: (json['routeNumber'] ?? '').toString(),
      type: (json['type'] ?? 'delay').toString(),
      title: (json['title'] ?? '').toString(),
      subtitle: (json['subtitle'] ?? '').toString(),
      reason: (json['reason'] ?? '').toString(),
      originalTime: (json['originalTime'] ?? '').toString(),
      newTime: (json['newTime'] ?? '').toString(),
      nextBus: (json['nextBus'] ?? '').toString(),
      createdAt: DateTime.tryParse((json['createdAt'] ?? '').toString()) ??
          DateTime.now(),
    );
  }
}
