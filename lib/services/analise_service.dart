import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';

class AnaliseService {
  final String _endpoint = '${ApiConfig.baseUrl}/api/analisar-imagem';

  /// POST /api/analisar-imagem?provedor=...
  /// Envia a imagem já convertida em Base64
  Future<String> analisarImagemBase64({
    required String imagemBase64,
    String provedor = 'analisadorAutomatico',
  }) async {
    final uri = Uri.parse(_endpoint).replace(
      queryParameters: {'provedor': provedor},
    );

    final response = await http.post(
      uri,
      headers: ApiConfig.headers,
      body: jsonEncode({'imagemBase64': imagemBase64}),
    );

    if (response.statusCode == 200) {
      return utf8.decode(response.bodyBytes);
    }
    throw Exception(
      'Erro ao analisar imagem (${response.statusCode}): ${response.body}',
    );
  }

  /// Atalho prático: recebe os bytes da foto (ex: de um XFile/ImagePicker)
  /// converte para Base64 e envia para o backend
  Future<String> analisarImagemBytes({
    required Uint8List bytes,
    String provedor = 'analisadorAutomatico',
  }) async {
    final base64String = base64Encode(bytes);
    return analisarImagemBase64(
      imagemBase64: base64String,
      provedor: provedor,
    );
  }
}