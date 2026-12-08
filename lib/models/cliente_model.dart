class ClienteModel {
  final int? id;
  final String nome;
  final String email;
  final String? telefone;

  ClienteModel({
    this.id,
    required this.nome,
    required this.email,
    this.telefone,
  });

  factory ClienteModel.fromJson(Map<String, dynamic> json) {
    return ClienteModel(
      id: json['id'],
      nome: json['nome'] ?? '',
      email: json['email'] ?? '',
      telefone: json['telefone'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'nome': nome,
      'email': email,
      if (telefone != null) 'telefone': telefone,
    };
  }
}