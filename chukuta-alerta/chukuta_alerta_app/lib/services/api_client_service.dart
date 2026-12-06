import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../model/app_constants.dart';
import 'server_discovery.dart';

class ApiException implements Exception {
  final int statusCode;
  final String message;
  ApiException(this.statusCode, this.message);

  @override
  String toString() => message;
}

class ApiClientService {
  Future<void> Function()? onSessionExpired;
  bool _expiring = false;
  static const String _tokenKey = 'chukuta_jwt_token';

  Future<void> guardarToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
  }

  Future<String?> obtenerToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_tokenKey);
  }

  Future<void> limpiarToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
  }

  Future _headers({bool auth = true}) async {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (auth) {
      final token = await obtenerToken();
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
    }
    return headers;
  }

  Future<dynamic> _procesarRespuesta(http.Response response, {bool auth = true}) async {
    if (auth && response.statusCode == 401 && !_expiring) {
      _expiring = true;
      try { await onSessionExpired?.call(); } finally { _expiring = false; }
    }
    final bodyText = utf8.decode(response.bodyBytes);
    dynamic data;
    try { data = bodyText.isNotEmpty ? jsonDecode(bodyText) : null; } on FormatException {
      if (response.statusCode >= 200 && response.statusCode < 300) throw ApiException(response.statusCode, 'Respuesta del servidor no válida.');
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return data;
    }

    String mensaje = 'Error de comunicación (${response.statusCode})';
    if (data is Map && data['detail'] != null) {
      if (data['detail'] is String) {
        mensaje = data['detail'];
      } else if (data['detail'] is List && (data['detail'] as List).isNotEmpty) {
        mensaje = data['detail'][0]['msg']?.toString() ?? mensaje;
      }
    }
    if (response.statusCode >= 500) mensaje = 'Servicio temporalmente no disponible. Intenta más tarde.';
    throw ApiException(response.statusCode, mensaje);
  }

  Future<void> _conectar() async {
    try { await ServerDiscovery.ensureServer(); }
    catch (_) { throw ApiException(0, 'No encontramos el servidor. Comprueba la red Wi-Fi e inténtalo nuevamente.'); }
  }

  Future<dynamic> get(String endpoint, {bool auth = true}) async {
    await _conectar();
    final uri = Uri.parse('${AppConstants.baseUrl}$endpoint');
    final resp = await http
        .get(uri, headers: await _headers(auth: auth))
        .timeout(const Duration(seconds: 12));
    return _procesarRespuesta(resp, auth: auth);
  }

  Future<dynamic> post(String endpoint, Map<String, dynamic> body, {bool auth = true}) async {
    await _conectar();
    final uri = Uri.parse('${AppConstants.baseUrl}$endpoint');
    final resp = await http
        .post(uri, headers: await _headers(auth: auth), body: jsonEncode(body))
        .timeout(const Duration(seconds: 12));
    return _procesarRespuesta(resp, auth: auth);
  }

  Future<dynamic> patch(String endpoint, Map<String, dynamic> body) async {
    await _conectar();
    final uri = Uri.parse('${AppConstants.baseUrl}$endpoint');
    final resp = await http
        .patch(uri, headers: await _headers(auth: true), body: jsonEncode(body))
        .timeout(const Duration(seconds: 12));
    return _procesarRespuesta(resp);
  }

  MediaType _detectarMediaType(String filename) {
    final lower = filename.toLowerCase();
    if (lower.endsWith('.png')) return MediaType('image', 'png');
    if (lower.endsWith('.webp')) return MediaType('image', 'webp');
    return MediaType('image', 'jpeg');
  }

  String _normalizarNombreArchivo(String filename) {
    if (filename.trim().isEmpty) return 'evidencia.jpg';
    final lower = filename.toLowerCase();
    if (lower.endsWith('.jpg') || lower.endsWith('.jpeg') || lower.endsWith('.png') || lower.endsWith('.webp')) {
      return filename;
    }
    return '$filename.jpg';
  }

  Future<dynamic> subirImagenMultipartBytes(
    String endpoint,
    Uint8List bytes, {
    required String filename,
    String? descripcion,
  }) async {
    await _conectar();
    final uri = Uri.parse('${AppConstants.baseUrl}$endpoint');
    final request = http.MultipartRequest('POST', uri);
    final token = await obtenerToken();
    if (token != null && token.isNotEmpty) {
      request.headers['Authorization'] = 'Bearer $token';
    }
    request.headers['Accept'] = 'application/json';

    if (descripcion != null && descripcion.isNotEmpty) {
      request.fields['descripcion'] = descripcion;
    }

    final nombreFinal = _normalizarNombreArchivo(filename);
    request.files.add(
      http.MultipartFile.fromBytes(
        'archivo',
        bytes,
        filename: nombreFinal,
        contentType: _detectarMediaType(nombreFinal),
      ),
    );

    final streamed = await request.send().timeout(const Duration(seconds: 25));
    final resp = await http.Response.fromStream(streamed).timeout(const Duration(seconds: 25));
    return _procesarRespuesta(resp);
  }
}