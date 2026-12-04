class User {
  final String username;
  final bool isAdmin;
  final String? token;

  User({required this.username, required this.isAdmin, this.token});

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      username: json['username'],
      isAdmin: json['isAdmin'] ?? false,
      token: json['token'],
    );
  }
}
