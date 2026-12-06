import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../model/app_constants.dart';

class ServerDiscovery {
  static const _channel = MethodChannel('chukuta/server_discovery');
  static const _override = String.fromEnvironment('CHUKUTA_SERVER_URL');
  static Future<void>? _pending;
  static DateTime? _resolvedAt;

  static Future<void> ensureServer() async {
    if (_override.isNotEmpty) {
      final uri = Uri.tryParse(_override);
      if (uri == null || !['http', 'https'].contains(uri.scheme) || uri.host.isEmpty || uri.userInfo.isNotEmpty || (uri.path.isNotEmpty && uri.path != '/') || uri.hasQuery || uri.hasFragment) {
        throw StateError('CHUKUTA_SERVER_URL debe ser una URL raíz válida.');
      }
      AppConstants.serverRootUrl = uri.origin;
      return;
    }
    if (_resolvedAt != null && DateTime.now().difference(_resolvedAt!) < const Duration(seconds: 15)) return;
    final existing = _pending;
    if (existing != null) return existing;
    final task = _discover();
    _pending = task;
    try { await task; } finally { _pending = null; }
  }

  static Future<void> _discover() async {
    if (kIsWeb || (defaultTargetPlatform != TargetPlatform.android && defaultTargetPlatform != TargetPlatform.iOS)) {
      throw StateError('Usa --dart-define=CHUKUTA_SERVER_URL=http://servidor:18080 en esta plataforma.');
    }
    final result = await _channel.invokeMapMethod<String, dynamic>('discover').timeout(const Duration(seconds: 12));
    final host = result?['host'] as String?;
    final port = result?['port'] as int?;
    if (host == null || host.isEmpty || port == null || port < 1 || port > 65535) {
      throw StateError('No se encontró el servidor Chukuta en la red local.');
    }
    AppConstants.serverRootUrl = Uri(scheme: 'http', host: host, port: port).origin;
    _resolvedAt = DateTime.now();
  }
}
