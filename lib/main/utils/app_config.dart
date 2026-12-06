import 'package:shared_preferences/shared_preferences.dart';
import 'dart:io';

import 'package:core/utils/platform_info.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:tmail_ui_user/features/login/data/network/config/oidc_constant.dart';

class AppConfig {
  const AppConfig._();

  static const int defaultMinInputLengthAutocomplete = 3;
  static const int warningAttachmentFileSizeInMegabytes = 10;
  static const int defaultLimitAutocomplete = 8;

  static const String appDashboardConfigurationPath = "configurations/app_dashboard.json";
  static const String attachmentKeywordsConfigurationPath = "configurations/attachment_keywords.json";
  static const String iOSKeychainSharingGroupId = 'KUT463DS29.com.linagora.ios.teammail.shared';
  static const String iOSKeychainSharingService = 'com.linagora.ios.teammail.sessions';
  static const String saasPlatform = 'saas';
  static const String linagoraPrivacyUrl = 'https://github.com/linagora/tmail-flutter/blob/master/privacy.md';
  static const String saasRegistrationUrl = 'https://sign-up.twake.app';
  static const String saasJmapServerUrl = 'https://jmap.twake.app';

  static String get baseUrl => dotenv.get('SERVER_URL', fallback: '');
  static String get domainRedirectUrl => dotenv.get('DOMAIN_REDIRECT_URL', fallback: '');
  static String get webOidcClientId => dotenv.get('WEB_OIDC_CLIENT_ID', fallback: '');
  /// Fixed identity provider of this build (the OIDC issuer, e.g. https://<tenant>.logto.app/oidc). Empty = ask the user (upstream behaviour).
  static String get oidcIssuer => dotenv.get('OIDC_ISSUER', fallback: '').trim();
  /// API resource indicator (RFC 8707) the access token is requested for. Explicit OIDC_RESOURCE wins; otherwise it follows the server the identity provider told us about (<origin>/jmap).
  static String get oidcResource {
    // OIDC_USE_RESOURCE=false: the identity provider has no API resource for the service (e.g. free tier); use the plain (opaque) access token.
    if (dotenv.get('OIDC_USE_RESOURCE', fallback: 'true').trim().toLowerCase() == 'false') return '';
    final explicit = dotenv.get('OIDC_RESOURCE', fallback: '').trim();
    if (explicit.isNotEmpty) return explicit;
    final server = _idpServerUrl == null ? null : Uri.tryParse(_idpServerUrl!);
    return server == null ? '' : '${server.origin}/jmap';
  }
  static String? _idpServerUrl;
  static const String _idpServerKey = 'rex_idp_server_url';
  static Future<void> loadIdpServer() async {
    _idpServerUrl = (await SharedPreferences.getInstance()).getString(_idpServerKey);
  }
  static Future<void> rememberIdpServer(Uri server) async {
    _idpServerUrl = server.toString();
    await (await SharedPreferences.getInstance()).setString(_idpServerKey, _idpServerUrl!);
  }
  /// The platform's service-discovery endpoint: with the access token it returns the tenant's service endpoints (JMAP URL etc.) as JSON.
  static String get platformDiscoveryUrl => dotenv.get('PLATFORM_DISCOVERY_URL', fallback: '').trim();
  /// Hosts (or domain suffixes) the identity provider may point this app to. Empty = any https host.
  static List<String> get allowedServerHosts => dotenv.get('ALLOWED_SERVER_HOSTS', fallback: '').split(',').map((e) => e.trim().toLowerCase()).where((e) => e.isNotEmpty).toList();
  /// True when the build is tied to one identity provider: no address entry. The server comes from SERVER_URL (managed override / test) or, by default, from the identity provider after sign-in.
  static bool get hasFixedServer => oidcIssuer.isNotEmpty;
  static String get mobileOidcClientId => dotenv.get('MOBILE_OIDC_CLIENT_ID', fallback: 'teammail-mobile');
  static bool get appGridDashboardAvailable {
    final supported = dotenv.get('APP_GRID_AVAILABLE', fallback: 'unsupported');
    if (supported == 'supported') {
      return true;
    }
    return false;
  }
  static bool get fcmAvailable {
    final supportedOtherPlatform = dotenv.get('FCM_AVAILABLE', fallback: 'unsupported');
    final supportedIOSPlatform = dotenv.get('IOS_FCM', fallback: 'unsupported');
    if (kIsWeb) return supportedOtherPlatform == 'supported';
    if (Platform.isIOS) {
      return supportedIOSPlatform == 'supported';
    } else {
      return supportedOtherPlatform == 'supported';
    }
  }
  static List<String> get oidcScopes {
    try {
      final envScopes = dotenv.get('OIDC_SCOPES', fallback: '');

      if (envScopes.isNotEmpty) {
        return envScopes.split(',');
      }

      return OIDCConstant.oidcScope;
    } catch (e) {
      return OIDCConstant.oidcScope;
    }
  }

  static String? get forwardWarningMessage {
    final forwardWarningMessage = dotenv.get(
      'FORWARD_WARNING_MESSAGE',
      fallback: '',
    );

    if (forwardWarningMessage.trim().isEmpty) {
      return null;
    }

    return forwardWarningMessage;
  }

  static String get _platformEnv => dotenv.get('PLATFORM', fallback: 'other');

  static bool get isSaasPlatForm => _platformEnv.toLowerCase() == saasPlatform;

  static bool get isWebSocketEchoPingEnabled => dotenv.get('WS_ECHO_PING', fallback: 'false') == 'true';

  static bool get isCozyIntegrationEnabled => dotenv.get('COZY_INTEGRATION', fallback: 'false') == 'true';

  static String get cozyExternalBridgeVersion => dotenv.get('COZY_EXTERNAL_BRIDGE_VERSION', fallback: '1.3.0');

  static bool get isForceEmailQueryEnabled =>
      dotenv.get('FORCE_EMAIL_QUERY', fallback: 'false') == 'true';

  static final RegExp _languageRegionSeparator = RegExp('[-_]');

  /// Language codes from `ALLOWED_LANGUAGES` (e.g. `mn,en`), lowercased and
  /// without region (`pt-BR` → `pt`). Empty means every language is allowed.
  /// Web only: the mobile apps always offer every language.
  static List<String> get allowedLanguageCodes {
    if (!PlatformInfo.isWeb || !dotenv.isInitialized) return [];

    return dotenv
        .get('ALLOWED_LANGUAGES', fallback: '')
        .split(',')
        .map((code) => code.trim().toLowerCase().split(_languageRegionSeparator).first)
        .where((code) => code.isNotEmpty)
        .toList();
  }

  /// Hosts an openApp deep link may point the app to.
  static List<String> get deepLinkAllowedHosts => [
    Uri.parse(saasRegistrationUrl).host,
    Uri.parse(saasJmapServerUrl).host,
  ];
}