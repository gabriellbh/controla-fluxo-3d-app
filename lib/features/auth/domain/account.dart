/// Conta com sessão. O nome só vem do banco: sem ele, a tela mostra o e-mail.
final class Account {
  const Account({required this.id, required this.email, this.name});

  final String id;
  final String email;
  final String? name;

  Account withName(String name) => Account(id: id, email: email, name: name);

  @override
  bool operator ==(Object other) =>
      other is Account &&
      other.id == id &&
      other.email == email &&
      other.name == name;

  @override
  int get hashCode => Object.hash(id, email, name);
}
