import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../models/produto_model.dart';

class ProdutoService {
  final String _endpoint = '${ApiConfig.baseUrl}/produtos';

  /// GET /produtos (com filtro opcional de postoId)
  Future<List<ProdutoModel>> listarTodos({int? postoId}) async {
    final uri = Uri.parse(_endpoint).replace(
      queryParameters: postoId != null ? {'postoId': postoId.toString()} : null,
    );

    final response = await http.get(uri, headers: ApiConfig.headers);

    if (response.statusCode == 200) {
      final List<dynamic> dados = jsonDecode(utf8.decode(response.bodyBytes));
      return dados.map((json) => ProdutoModel.fromJson(json)).toList();
    }
    throw Exception('Erro ao listar produtos: ${response.statusCode}');
  }

  /// GET /produtos/{id}
  Future<ProdutoModel> buscarPorId(int id) async {
    final uri = Uri.parse('$_endpoint/$id');
    final response = await http.get(uri, headers: ApiConfig.headers);

    if (response.statusCode == 200) {
      return ProdutoModel.fromJson(jsonDecode(utf8.decode(response.bodyBytes)));
    }
    throw Exception('Produto não encontrado: ${response.statusCode}');
  }

  /// POST /produtos
  Future<ProdutoModel> salvar(ProdutoModel produto) async {
    final uri = Uri.parse(_endpoint);
    final response = await http.post(
      uri,
      headers: ApiConfig.headers,
      body: jsonEncode(produto.toRequestJson()),
    );

    if (response.statusCode == 201) {
      return ProdutoModel.fromJson(jsonDecode(utf8.decode(response.bodyBytes)));
    }
    throw Exception('Erro ao cadastrar produto: ${response.statusCode}');
  }

  /// PUT /produtos/{id}/preco
  Future<ProdutoModel> atualizarPreco({
    required int id,
    required double novoPreco,
    DateTime? dataHora,
  }) async {
    final uri = Uri.parse('$_endpoint/$id/preco');
    final body = {
      'novoPreco': novoPreco,
      'dataHora': (dataHora ?? DateTime.now()).toIso8601String(),
    };

    final response = await http.put(
      uri,
      headers: ApiConfig.headers,
      body: jsonEncode(body),
    );

    if (response.statusCode == 200) {
      return ProdutoModel.fromJson(jsonDecode(utf8.decode(response.bodyBytes)));
    }
    throw Exception('Erro ao atualizar preço: ${response.statusCode}');
  }
}