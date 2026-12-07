import 'dart:convert';
import 'package:http/http.dart' as http;

class PostoService {
  final String baseUrl = 'http://SEU_SERVIDOR:3000';

  Future<void> cadastrarPosto({
    required String nome,
    required String endereco,
  }) async {
    final resposta = await http.post(
      Uri.parse('$baseUrl/postos'),
      headers: {
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'nome': nome,
        'endereco': endereco,
      }),
    );

    if (resposta.statusCode != 200 &&
        resposta.statusCode != 201) {
      throw Exception('Erro ao cadastrar posto');
    }
  }
}