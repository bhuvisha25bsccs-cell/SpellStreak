enum AuthRole { child, guardian }

extension AuthRoleLabel on AuthRole {
  String get label => switch (this) {
    AuthRole.child => 'Child',
    AuthRole.guardian => 'Parent / Guardian',
  };
}

class AuthAccount {
  const AuthAccount({
    required this.id,
    required this.email,
    required this.name,
    required this.role,
    this.guardianId,
  });

  final String id;
  final String email;
  final String name;
  final AuthRole role;
  final String? guardianId;

  bool get isGuardian => role == AuthRole.guardian;
  bool get isChild => role == AuthRole.child;

  Map<String, Object?> toJson() => {
    'id': id,
    'email': email,
    'name': name,
    'role': role.name,
    'guardianId': guardianId,
  };

  factory AuthAccount.fromJson(Map<String, Object?> json) => AuthAccount(
    id: json['id']! as String,
    email: json['email']! as String,
    name: json['name']! as String,
    role: AuthRole.values.byName(json['role']! as String),
    guardianId: json['guardianId'] as String?,
  );
}
