import 'dart:convert';

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:get_storage/get_storage.dart';
import 'package:http/http.dart' as http;

import 'env_utils.dart';

class TenantConfig {
  final String tenant;
  final String baseUrl;
  final String? skinUrl;
  final String? displayName;
  final Map<String, dynamic> features;

  TenantConfig({
    required this.tenant,
    required this.baseUrl,
    this.skinUrl,
    this.displayName,
    Map<String, dynamic>? features,
  }) : features = features ?? <String, dynamic>{};

  factory TenantConfig.fromJson(Map<String, dynamic> json) {
    return TenantConfig(
      tenant: json['tenant'] as String,
      baseUrl: json['baseUrl'] as String,
      skinUrl: json['skinUrl'] as String?,
      displayName: json['displayName'] as String?,
      features: (json['features'] as Map<String, dynamic>?) ?? <String, dynamic>{},
    );
  }
}

Future<TenantConfig> fetchTenantConfig(String username) async {
  final routerBase = resolveActiveRouterBaseUrl();
  final uri = Uri.parse('$routerBase/mobile/resolve-tenant');

  try {
    final response = await http.post(
      uri,
      headers: <String, String>{'Content-Type': 'application/json'},
      body: jsonEncode(<String, String>{'username': username}),
    );

    if (response.statusCode != 200) {
      throw Exception(
        'Router resolve-tenant failed (${response.statusCode}): ${response.body}',
      );
    }

    final Map<String, dynamic> body = jsonDecode(response.body) as Map<String, dynamic>;
    return TenantConfig.fromJson(body);
  } catch (error) {
    throw Exception('Failed to fetch tenant config: $error');
  }
}

const _kLastUsernameKey = 'last_username';
const _kLastBaseUrlKey = 'last_base_url';
const _kLastSkinUrlKey = 'last_skin_url';
const _kLastTenantKey = 'last_tenant';

Future<void> cacheTenantConfig(String username, TenantConfig cfg) async {
  final storage = GetStorage();
  await storage.write(_kLastUsernameKey, username);
  await storage.write(_kLastBaseUrlKey, cfg.baseUrl);
  await storage.write(_kLastSkinUrlKey, cfg.skinUrl);
  await storage.write(_kLastTenantKey, cfg.tenant);
}

TenantConfig? loadCachedTenantConfig() {
  final storage = GetStorage();
  final tenant = storage.read<String>(_kLastTenantKey);
  final baseUrl = storage.read<String>(_kLastBaseUrlKey);
  final skinUrl = storage.read<String>(_kLastSkinUrlKey);

  if (tenant == null || baseUrl == null || tenant.isEmpty || baseUrl.isEmpty) {
    return null;
  }

  return TenantConfig(
    tenant: tenant,
    baseUrl: baseUrl,
    skinUrl: skinUrl,
  );
}

String? loadCachedBaseUrl() {
  final storage = GetStorage();
  return storage.read<String>(_kLastBaseUrlKey);
}

String buildSkinUrlFromCacheOrEnv() {
  final cached = loadCachedTenantConfig();
  if (cached != null) {
    if (cached.skinUrl != null && cached.skinUrl!.isNotEmpty) {
      return cached.skinUrl!;
    }

    if (cached.baseUrl.isNotEmpty) {
      final normalizedBase = _normalizeBaseUrl(cached.baseUrl);
      return '$normalizedBase/mobile-skin';
    }
  }

  final envBase = (dotenv.env['URL'] ?? '').trim();
  if (envBase.isEmpty) {
    return '';
  }

  final normalized = _normalizeBaseUrl(envBase);
  return '$normalized/mobile-skin';
}

String _normalizeBaseUrl(String url) {
  if (url.isEmpty) {
    return url;
  }
  return url.endsWith('/') ? url.substring(0, url.length - 1) : url;
}

Future<void> login(String username, String password) async {
  final cfg = await fetchTenantConfig(username);

  final manager = getManager();
  manager.open(cfg.baseUrl);

  await manager.post('do-loginAction', <String, dynamic>{
    'user': username,
    'password': password,
  });

  await cacheTenantConfig(username, cfg);
}

// Stub to represent some HTTP manager defined elsewhere in the project.
dynamic getManager() {
  throw UnimplementedError('Replace with real HTTP manager retrieval');
}
