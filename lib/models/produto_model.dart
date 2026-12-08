class ProdutoModel {
  final int? id;
  final String nome;
  final double? ultimoPreco;
  final DateTime? dataHora;
  final int? postoId;

  ProdutoModel({
    this.id,
    required this.nome,
    this.ultimoPreco,
    this.dataHora,
    this.postoId,
  });

  factory ProdutoModel.fromJson(Map<String, dynamic> json) {
    return ProdutoModel(
      id: json['id'],
      nome: json['nome'] ?? '',
      ultimoPreco: (json['ultimoPreco'] as num?)?.toDouble(),
      dataHora: json['dataHora'] != null
          ? DateTime.tryParse(json['dataHora'].toString())
          : null,
      postoId: json['postoId'] ?? (json['posto'] != null ? json['posto']['id'] : null),
    );
  }

  /// Usado para enviar no POST /produtos (ProdutoRequest)
  Map<String, dynamic> toRequestJson() {
    return {
      'nome': nome,
      'postoId': postoId,
      if (ultimoPreco != null) 'ultimoPreco': ultimoPreco,
    };
  }
}