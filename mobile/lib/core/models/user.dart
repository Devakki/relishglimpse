import 'photographer.dart';

class User {
  final int id;
  final String name;
  final String email;
  final String role;
  final Photographer? photographer;

  User({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.photographer,
  });

  factory User.fromJson(Map<String, dynamic> json) => User(
        id: json['id'],
        name: json['name'],
        email: json['email'],
        role: json['role'] ?? 'photographer',
        photographer: json['photographer'] != null
            ? Photographer.fromJson(json['photographer'])
            : null,
      );
}
