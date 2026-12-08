import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../models/posto_model.dart';

class PostoService {
  final String _endpoint = '${ApiConfig.baseUrl}/postos';

  /// GET /postos (com filtro opcional de cidade)
  Future<List<PostoModel>> listar({String? cidade}) async {
    final uri = Uri.parse(_endpoint).replace(
      queryParameters: (cidade != null && cidade.isNotEmpty)
          ? {'cidade': cidade}
          : null,
    );

    final response = await http.get(uri, headers: ApiConfig.headers);

    if (response.statusCode == 200) {
      final List<dynamic> dados = jsonDecode(utf8.decode(response.bodyBytes));
      return dados.map((json) => PostoModel.fromJson(json)).toList();
    }
    throw Exception('Erro ao listar postos: ${response.statusCode}');
  }

  /// GET /postos/cidades
  Future<List<String>> listarCidades() async {
    final uri = Uri.parse('$_endpoint/cidades');
    final response = await http.get(uri, headers: ApiConfig.headers);

    if (response.statusCode == 200) {
      final List<dynamic> dados = jsonDecode(utf8.decode(response.bodyBytes));
      return dados.map((c) => c.toString()).toList();
    }
    throw Exception('Erro ao listar cidades: ${response.statusCode}');
  }

  /// GET /postos/proximos?lat=...&lng=...&raioKm=...&cidade=...
  Future<List<PostoProximoModel>> buscarProximos({
    required double lat,
    required double lng,
    double raioKm = 5,
    String? cidade,
  }) async {
    final params = <String, String>{
      'lat': lat.toString(),
      'lng': lng.toString(),
      'raioKm': raioKm.toString(),
    };
    if (cidade != null && cidade.isNotEmpty) {
      params['cidade'] = cidade;
    }

    final uri = Uri.parse('$_endpoint/proximos').replace(queryParameters: params);
    final response = await http.get(uri, headers: ApiConfig.headers);

    if (response.statusCode == 200) {
      final List<dynamic> dados = jsonDecode(utf8.decode(response.bodyBytes));
      return dados.map((json) => PostoProximoModel.fromJson(json)).toList();
    }
    throw Exception('Erro ao buscar postos próximos: ${response.statusCode}');
  }

  /// GET /postos/{id}
  Future<PostoModel> buscarPorId(int id) async {
    final uri = Uri.parse('$_endpoint/$id');
    final response = await http.get(uri, headers: ApiConfig.headers);

    if (response.statusCode == 200) {
      return PostoModel.fromJson(jsonDecode(utf8.decode(response.bodyBytes)));
    }
    throw Exception('Posto não encontrado: ${response.statusCode}');
  }

  /// POST /postos
  Future<PostoModel> cadastrar(PostoModel posto) async {
    final uri = Uri.parse(_endpoint);
    final response = await http.post(
      uri,
      headers: ApiConfig.headers,
      body: jsonEncode(posto.toRequestJson()),
    );

    if (response.statusCode == 201) {
      return PostoModel.fromJson(jsonDecode(utf8.decode(response.bodyBytes)));
    }
    throw Exception('Erro ao cadastrar posto: ${response.statusCode}');
  }

  /// PUT /postos/{id}
  Future<PostoModel> atualizar(int id, PostoModel posto) async {
    final uri = Uri.parse('$_endpoint/$id');
    final response = await http.put(
      uri,
      headers: ApiConfig.headers,
      body: jsonEncode(posto.toRequestJson()),
    );

    if (response.statusCode == 200) {
      return PostoModel.fromJson(jsonDecode(utf8.decode(response.bodyBytes)));
    }
    throw Exception('Erro ao atualizar posto: ${response.statusCode}');
  }

  /// DELETE /postos/{id}
  Future<void> excluir(int id) async {
    final uri = Uri.parse('$_endpoint/$id');
    final response = await http.delete(uri, headers: ApiConfig.headers);

    if (response.statusCode != 204) {
      throw Exception('Erro ao excluir posto: ${response.statusCode}');
    }
  }

  /// GET /postos/{id}/produtos
  /// Retorna o Map bruto por enquanto até criarmos o ProdutoModel
Future<Map<String, dynamic>> buscarProdutosDoPosto(int id) async {    
  final uri = Uri.parse('$_endpoint/$id/produtos');
    final response = await http.get(uri, headers: ApiConfig.headers);

    if (response.statusCode == 200) {
      return jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    }
    throw Exception('Erro ao buscar produtos do posto: ${response.statusCode}');
  }
}