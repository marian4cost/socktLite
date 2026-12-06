class UserSession {
  const UserSession(
    this.id,
    this.username,
    this.email,
    this.firstName,
    this.token,
  );
  final int id;
  final String username, email, firstName, token;
  factory UserSession.fromJson(Map<String, dynamic> json, String token) =>
      UserSession(
        json['id'] as int,
        json['username'] as String,
        json['email'] as String? ?? '',
        json['firstName'] as String? ?? '',
        token,
      );
}
