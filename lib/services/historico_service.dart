import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../models/historico_model.dart';

class HistoricoService {
  final String _endpoint = '${ApiConfig.baseUrl}/historicos';

  /// GET /historicos (com filtro opcional de produtoId)
  Future<List<HistoricoModel>> listar({int? produtoId}) async {
    final uri = Uri.parse(_endpoint).replace(
      queryParameters:
          produtoId != null ? {'produtoId': produtoId.toString()} : null,
    );

    final response = await http.get(uri, headers: ApiConfig.headers);

    if (response.statusCode == 200) {
      final List<dynamic> dados = jsonDecode(utf8.decode(response.bodyBytes));
      return dados.map((json) => HistoricoModel.fromJson(json)).toList();
    }
    throw Exception('Erro ao listar histórico: ${response.statusCode}');
  }

  /// POST /historicos
  Future<HistoricoModel> registrar({
    required int produtoId,
    required double preco,
    DateTime? dataHora,
  }) async {
    final uri = Uri.parse(_endpoint);
    final body = {
      'produtoId': produtoId,
      'preco': preco,
      if (dataHora != null) 'dataHora': dataHora.toIso8601String(),
    };

    final response = await http.post(
      uri,
      headers: ApiConfig.headers,
      body: jsonEncode(body),
    );

    if (response.statusCode == 201) {
      return HistoricoModel.fromJson(
          jsonDecode(utf8.decode(response.bodyBytes)));
    }
    throw Exception('Erro ao registrar coleta: ${response.statusCode}');
  }
}