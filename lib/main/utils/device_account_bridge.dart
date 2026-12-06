import 'package:core/utils/app_logger.dart';
import 'package:core/utils/platform_info.dart';
import 'package:flutter/services.dart';
import 'package:model/oidc/oidc_configuration.dart';
import 'package:model/oidc/token_oidc.dart';

/// Registers the signed-in user as a shared Android device account
/// (`info.rex.libre.account`, shown in Settings > Accounts) so other Libre Corp
/// apps can start signed in. Design: next/twake/device-account-design.md.
/// Android only; every call is best-effort and never breaks sign-in.
class DeviceAccountBridge {
  static const MethodChannel _channel = MethodChannel('info.rex.libre/account');

  static bool get _supported => PlatformInfo.isAndroid;

  static Future<void> register({
    required String email,
    required TokenOIDC token,
    required OIDCConfiguration config,
    String? servicesJson,
  }) async {
    if (!_supported || email.isEmpty) return;
    try {
      await _channel.invokeMethod('addAccount', {
        'email': email,
        'refreshToken': token.refreshToken,
        'accessToken': token.token,
        'expiresAt': token.expiredTime?.millisecondsSinceEpoch ?? 0,
        'issuer': config.authority,
        'clientId': config.clientId,
        'services': servicesJson,
      });
    } catch (e) {
      logWarning('DeviceAccountBridge::register failed: $e');
    }
  }

  static Future<void> updateTokens(TokenOIDC token) async {
    if (!_supported) return;
    try {
      await _channel.invokeMethod('updateTokens', {
        'accessToken': token.token,
        'refreshToken': token.refreshToken,
        'expiresAt': token.expiredTime?.millisecondsSinceEpoch ?? 0,
      });
    } catch (e) {
      logWarning('DeviceAccountBridge::updateTokens failed: $e');
    }
  }

  static Future<void> remove() async {
    if (!_supported) return;
    try {
      await _channel.invokeMethod('removeAccount');
    } catch (e) {
      logWarning('DeviceAccountBridge::remove failed: $e');
    }
  }
}
