
import 'package:core/presentation/state/failure.dart';
import 'package:core/presentation/state/success.dart';
import 'package:core/utils/app_logger.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter/services.dart';
import 'package:model/account/authentication_type.dart';
import 'package:model/account/personal_account.dart';
import 'package:model/oidc/oidc_configuration.dart';
import 'package:model/oidc/token_oidc.dart';
import 'package:tmail_ui_user/features/login/data/network/platform_discovery.dart';
import 'package:tmail_ui_user/features/login/domain/exceptions/login_exception.dart';
import 'package:tmail_ui_user/main/utils/app_config.dart';
import 'package:tmail_ui_user/features/login/domain/extensions/oidc_configuration_extensions.dart';
import 'package:tmail_ui_user/features/login/domain/repository/account_repository.dart';
import 'package:tmail_ui_user/features/login/domain/repository/authentication_oidc_repository.dart';
import 'package:tmail_ui_user/features/login/domain/repository/credential_repository.dart';
import 'package:tmail_ui_user/features/login/domain/state/get_token_oidc_state.dart';

class GetTokenOIDCInteractor {

  final AuthenticationOIDCRepository authenticationOIDCRepository;
  final AccountRepository _accountRepository;
  final CredentialRepository _credentialRepository;

  GetTokenOIDCInteractor(this._credentialRepository, this.authenticationOIDCRepository, this._accountRepository);

  Stream<Either<Failure, Success>> execute(Uri? baseUri, OIDCConfiguration config) async* {
    try {
      yield Right<Failure, Success>(GetTokenOIDCLoading());
      final tokenOIDC = await authenticationOIDCRepository.getTokenOIDC(
        config.clientId,
        config.redirectUrl,
        config.discoveryUrl,
        config.scopes,
        loginHint: config.loginHint,
      );

      var token = tokenOIDC;
      var server = baseUri;
      if (server == null) {
        // Service discovery: the platform tells us where this tenant's mail service is.
        final services = await PlatformDiscovery.resolve(token.token);
        server = services.jmapUrl;
        await AppConfig.rememberIdpServer(server);
        // Ask again for an access token bound to that service (RFC 8707 resource), so the JMAP server accepts it.
        if (AppConfig.oidcResource.isNotEmpty) {
          token = await authenticationOIDCRepository.refreshTokenOIDC(
            config.clientId, config.redirectUrl, config.discoveryUrl, config.scopes, token);
        }
      }

      await Future.wait([
        _credentialRepository.saveBaseUrl(server),
        authenticationOIDCRepository.persistTokenOIDC(token),
        authenticationOIDCRepository.persistOidcConfiguration(config),
      ]);

      await _accountRepository.setCurrentAccount(
        PersonalAccount(
          token.tokenIdHash,
          AuthenticationType.oidc,
          isSelected: true
        )
      );
      yield Right<Failure, Success>(GetTokenOIDCSuccess(
        token,
        config,
        server,
      ));
    } on PlatformException catch (e) {
      logWarning('GetTokenOIDCInteractor::execute(): PlatformException ${e.message} - ${e.stacktrace}');
      if (NoSuitableBrowserForOIDCException.verifyException(e)) {
        yield Left<Failure, Success>(GetTokenOIDCFailure(
          NoSuitableBrowserForOIDCException(),
          ssoConfirmed: config.ssoConfirmed,
        ));
      } else {
        yield Left<Failure, Success>(
          GetTokenOIDCFailure(e, ssoConfirmed: config.ssoConfirmed),
        );
      }
    } catch (e) {
      logWarning('GetTokenOIDCInteractor::execute(): $e');
      yield Left<Failure, Success>(
        GetTokenOIDCFailure(e, ssoConfirmed: config.ssoConfirmed),
      );
    }
  }
}