class AppUser {
  final String id;
  final String name;
  final String email;
  final String createdAt;
  final bool isGuest;

  AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.createdAt,
    this.isGuest = false,
  });

  factory AppUser.fromJson(Map<String, dynamic> json) {
    return AppUser(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      createdAt: (json['createdAt'] ?? DateTime.now().toIso8601String()).toString(),
      isGuest: json['isGuest'] == true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'createdAt': createdAt,
      'isGuest': isGuest,
    };
  }
}
