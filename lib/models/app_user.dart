enum UserRole {
  client('client', 'Клиент'),
  waiter('waiter', 'Официант'),
  admin('admin', 'Администратор');

  final String code;
  final String label;

  const UserRole(this.code, this.label);

  static UserRole fromCode(String? code) {
    for (final role in UserRole.values) {
      if (role.code == code) return role;
    }
    return UserRole.client;
  }
}

class AppUser {
  final String id;
  final String email;
  final String name;
  final String phone;
  final UserRole role;

  const AppUser({
    required this.id,
    required this.email,
    required this.name,
    this.phone = '',
    required this.role,
  });

  bool get isClient => role == UserRole.client;
  bool get isWaiter => role == UserRole.waiter;
  bool get isAdmin => role == UserRole.admin;

  AppUser copyWith({
    String? id,
    String? email,
    String? name,
    String? phone,
    UserRole? role,
  }) {
    return AppUser(
      id: id ?? this.id,
      email: email ?? this.email,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      role: role ?? this.role,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'email': email,
    'name': name,
    'phone': phone,
    'role': role.code,
  };

  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
    id: json['id'] as String? ?? '',
    email: json['email'] as String? ?? '',
    name: json['name'] as String? ?? '',
    phone: json['phone'] as String? ?? '',
    role: UserRole.fromCode(json['role'] as String?),
  );
}
