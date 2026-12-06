class UserModel {
  final String id;
  final String uniId;
  final String name;
  final String role;
  final List<String> savedRoutes;

  UserModel({
    required this.id,
    required this.uniId,
    required this.name,
    required this.role,
    required this.savedRoutes,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: (json['id'] ?? json['_id'] ?? '').toString(),
      uniId: (json['uniId'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      role: (json['role'] ?? 'student').toString(),
      savedRoutes: (json['savedRoutes'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'uniId': uniId,
        'name': name,
        'role': role,
        'savedRoutes': savedRoutes,
      };
}
