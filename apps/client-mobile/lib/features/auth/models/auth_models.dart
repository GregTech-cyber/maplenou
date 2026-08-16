class LoginRequest {
  final String email;
  final String password;
  const LoginRequest({required this.email, required this.password});
  Map<String, dynamic> toJson() => {'email': email, 'password': password};
}

class RegisterRequest {
  final String name;
  final String email;
  final String password;
  final String phone;
  final String role; // 'BUYER' | 'SELLER'

  const RegisterRequest({
    required this.name,
    required this.email,
    required this.password,
    required this.phone,
    required this.role,
  });

  Map<String, dynamic> toJson() => {
    'name':     name,
    'email':    email,
    'password': password,
    'phone':    phone,
    'role':     role,
  };
}

class AuthUser {
  final String token;
  final String userId;
  final String name;
  final String email;
  final String role;

  const AuthUser({
    required this.token,
    required this.userId,
    required this.name,
    required this.email,
    required this.role,
  });

  factory AuthUser.fromJson(Map<String, dynamic> json) => AuthUser(
    token:  json['token']  as String,
    userId: json['userId'] as String,
    name:   json['name']   as String,
    email:  json['email']  as String,
    role:   json['role']   as String,
  );
}