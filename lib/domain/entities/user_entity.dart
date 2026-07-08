class UserEntity {
  final String uid;
  final String? name;
  final String? email;
  final String? photoURL;

  UserEntity({
    required this.uid,
    this.name,
    this.email,
    this.photoURL,
  });
}
