class HistoricoModel {
  final int? id;
  final int? produtoId;
  final double preco;
  final DateTime? dataHora;

  HistoricoModel({
    this.id,
    this.produtoId,
    required this.preco,
    this.dataHora,
  });

  factory HistoricoModel.fromJson(Map<String, dynamic> json) {
    return HistoricoModel(
      id: json['id'],
      produtoId: json['produtoId'] ??
          (json['produto'] != null ? json['produto']['id'] : null),
      preco: (json['preco'] as num?)?.toDouble() ?? 0.0,
      dataHora: json['dataHora'] != null
          ? DateTime.tryParse(json['dataHora'].toString())
          : null,
    );
  }

  /// Usado para enviar no POST /historicos (HistoricoRequest)
  Map<String, dynamic> toRequestJson() {
    return {
      'produtoId': produtoId,
      'preco': preco,
      if (dataHora != null) 'dataHora': dataHora!.toIso8601String(),
    };
  }
}