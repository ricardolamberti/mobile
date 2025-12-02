import 'package:flutter_dotenv/flutter_dotenv.dart';

String _normalizeBase(String url) {
  if (url.isEmpty) {
    return url;
  }
  return url.endsWith('/') ? url.substring(0, url.length - 1) : url;
}

String resolveActiveRouterBaseUrl() {
  final active = (dotenv.env['ROUTER_ACTIVE'] ?? 'PROD').trim();
  final normalizedActive = active.isEmpty ? 'PROD' : active.toUpperCase();
  final envKey = 'URL_ROUTER_$normalizedActive';
  final base = (dotenv.env[envKey] ?? '').trim();

  if (base.isEmpty) {
    throw Exception('Router URL not found for key: $envKey');
  }

  return _normalizeBase(base);
}
