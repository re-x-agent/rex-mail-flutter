import 'package:tmail_ui_user/features/login/domain/model/company_server_login_info.dart';
import 'package:tmail_ui_user/features/login/presentation/login_form_type.dart';
import 'package:tmail_ui_user/main/routes/router_arguments.dart';

class LoginArguments extends RouterArguments {

  final LoginFormType loginFormType;
  final CompanyServerLoginInfo? loginInfo;

  /// Sign in straight at the identity provider this build is tied to (env.file OIDC_ISSUER), without asking for an address.
  final bool fixedServer;

  LoginArguments(this.loginFormType, {this.loginInfo, this.fixedServer = false});

  @override
  List<Object?> get props => [loginFormType, loginInfo, fixedServer];
}