import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:tmail_ui_user/main/utils/app_config.dart';

class PlatformDiscoveryException implements Exception {
  final String message;
  const PlatformDiscoveryException(this.message);
  @override
  String toString() => 'PlatformDiscoveryException: $message';
}

/// The service endpoints the platform returns for the signed-in tenant.
class PlatformServices {
  final String? tenant;
  final Uri jmapUrl;
  const PlatformServices(this.tenant, this.jmapUrl);
}

/// Service discovery: the app only knows where the identity provider and the platform's discovery endpoint are.
/// With the access token, the discovery endpoint answers with the tenant's service endpoints:
///   { "tenant": "...", "services": { "jmap": { "url": "https://..." } } }
/// The tenant is decided on the platform side, from the token (organization / verified e-mail).
class PlatformDiscovery {
  static Future<PlatformServices> resolve(String accessToken, {Dio? dio}) async {
    final endpoint = AppConfig.platformDiscoveryUrl;
    if (endpoint.isEmpty) throw const PlatformDiscoveryException('no discovery endpoint configured');
    final response = await (dio ?? Dio()).get<dynamic>(
      endpoint,
      options: Options(headers: {'Authorization': 'Bearer $accessToken', 'Accept': 'application/json'}, responseType: ResponseType.plain),
    );
    final data = response.data;
    final json = jsonDecode(data is String ? data : jsonEncode(data));
    final services = json is Map ? json['services'] : null;
    final jmap = services is Map ? services['jmap'] : null;
    final url = jmap is Map ? jmap['url'] : null;
    final server = validate(url is String ? url : null);
    if (server == null) throw const PlatformDiscoveryException('no usable JMAP endpoint in the discovery answer');
    return PlatformServices(json['tenant'] is String ? json['tenant'] as String : null, server);
  }

  /// https only, and (when configured) only hosts the build allows, so the token is never sent anywhere unexpected.
  static Uri? validate(String? raw, {List<String>? allowedHosts}) {
    final uri = raw == null ? null : Uri.tryParse(raw.trim());
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty || uri.hasQuery || uri.userInfo.isNotEmpty) return null;
    final allowed = allowedHosts ?? AppConfig.allowedServerHosts;
    if (allowed.isNotEmpty) {
      final host = uri.host.toLowerCase();
      if (!allowed.any((a) => host == a || host.endsWith('.$a'))) return null;
    }
    return uri;
  }
}
