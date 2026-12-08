class PostoModel {
  final int? id;
  final String nome;
  final String endereco;
  final String cidade;
  final double? latitude;
  final double? longitude;

  PostoModel({
    this.id,
    required this.nome,
    required this.endereco,
    required this.cidade,
    this.latitude,
    this.longitude,
  });

  factory PostoModel.fromJson(Map<String, dynamic> json) {
    return PostoModel(
      id: json['id'],
      nome: json['nome'] ?? '',
      endereco: json['endereco'] ?? '',
      cidade: json['cidade'] ?? '',
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
    );
  }

  /// Usado para enviar no POST e PUT (PostoRequest)
  Map<String, dynamic> toRequestJson() {
    return {
      'nome': nome,
      'endereco': endereco,
      'cidade': cidade,
    };
  }
}

class PostoProximoModel {
  final int id;
  final String nome;
  final String endereco;
  final String cidade;
  final double? latitude;
  final double? longitude;
  final double? distanciaKm;

  PostoProximoModel({
    required this.id,
    required this.nome,
    required this.endereco,
    required this.cidade,
    this.latitude,
    this.longitude,
    this.distanciaKm,
  });

  factory PostoProximoModel.fromJson(Map<String, dynamic> json) {
    return PostoProximoModel(
      id: json['id'] ?? 0,
      nome: json['nome'] ?? '',
      endereco: json['endereco'] ?? '',
      cidade: json['cidade'] ?? '',
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      distanciaKm: (json['distanciaKm'] as num?)?.toDouble(),
    );
  }
}