import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../models/cliente_model.dart';

class ClienteService {
  final String _endpoint = '${ApiConfig.baseUrl}/clientes';

  /// GET /clientes
  Future<List<ClienteModel>> listar() async {
    final uri = Uri.parse(_endpoint);
    final response = await http.get(uri, headers: ApiConfig.headers);

    if (response.statusCode == 200) {
      final List<dynamic> dados = jsonDecode(utf8.decode(response.bodyBytes));
      return dados.map((json) => ClienteModel.fromJson(json)).toList();
    }
    throw Exception('Erro ao listar clientes: ${response.statusCode}');
  }

  /// POST /clientes
  Future<ClienteModel> adicionar(ClienteModel cliente) async {
    final uri = Uri.parse(_endpoint);
    final response = await http.post(
      uri,
      headers: ApiConfig.headers,
      body: jsonEncode(cliente.toJson()),
    );

    if (response.statusCode == 201) {
      return ClienteModel.fromJson(jsonDecode(utf8.decode(response.bodyBytes)));
    }
    throw Exception('Erro ao cadastrar cliente: ${response.statusCode}');
  }

  /// PUT /clientes/{id}
  Future<ClienteModel> atualizar(int id, ClienteModel cliente) async {
    final uri = Uri.parse('$_endpoint/$id');
    final response = await http.put(
      uri,
      headers: ApiConfig.headers,
      body: jsonEncode(cliente.toJson()),
    );

    if (response.statusCode == 200) {
      return ClienteModel.fromJson(jsonDecode(utf8.decode(response.bodyBytes)));
    }
    throw Exception('Erro ao atualizar cliente: ${response.statusCode}');
  }

  /// DELETE /clientes/{id}
  Future<void> excluir(int id) async {
    final uri = Uri.parse('$_endpoint/$id');
    final response = await http.delete(uri, headers: ApiConfig.headers);

    if (response.statusCode != 204) {
      throw Exception('Erro ao excluir cliente: ${response.statusCode}');
    }
  }
}