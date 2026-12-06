import 'package:tmail_ui_user/main/utils/app_config.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:linagora_design_flutter/linagora_design_flutter.dart';
import 'package:tmail_ui_user/features/starting_page/presentation/twake_welcome/twake_welcome_controller.dart';
import 'package:tmail_ui_user/features/starting_page/presentation/twake_welcome/twake_welcome_view_style.dart';
import 'package:tmail_ui_user/main/localizations/app_localizations.dart';

class TwakeWelcomeView extends GetWidget<TwakeWelcomeController> {

  const TwakeWelcomeView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown
    ]);

    if (AppConfig.hasFixedServer) {
      return Scaffold(
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 96,
                    height: 96,
                    decoration: BoxDecoration(
                      color: const Color(0xFF1F6FEB),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: const Icon(Icons.mail_outline, color: Colors.white, size: 52),
                  ),
                  const SizedBox(height: 24),
                  const Text('RE-X Mail', style: TextStyle(fontSize: 32, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  Text(Uri.parse(AppConfig.baseUrl).host, style: const TextStyle(fontSize: 14, color: Colors.black54)),
                  const SizedBox(height: 40),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: FilledButton(
                      onPressed: controller.onClickSignInAtFixedServer,
                      child: Text(AppLocalizations.of(context).signIn.capitalizeFirst ?? 'Sign in'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }
    return TwakeWelcomeScreen(
      logo: Padding(
        padding: const EdgeInsetsDirectional.only(bottom: 16),
        child: SvgPicture.asset(
          controller.imagePaths.icLogoTwakeWelcome,
          fit: BoxFit.fill,
        ),
      ),
      focusColor: Colors.transparent,
      hoverColor: Colors.transparent,
      highlightColor: Colors.transparent,
      overlayColor: WidgetStateProperty.all(Colors.transparent),
      signInTitle: AppLocalizations.of(context).signIn.capitalizeFirst ?? '',
      onSignInOnTap: () => controller.onClickSignIn(context),
      onCreateTwakeIdOnTap: () => controller.onSignUpTwakeWorkplace(context),
      createTwakeIdTitle: AppLocalizations.of(context).createTwakeId,
      useCompanyServerTitle: AppLocalizations.of(context).useCompanyServer,
      description: AppLocalizations.of(context).descriptionWelcomeTo,
      descriptionTextStyle: TwakeWelcomeViewStyle.descriptionTextStyle,
      privacyPolicy: AppLocalizations.of(context).privacyPolicy,
      descriptionPrivacyPolicy: AppLocalizations.of(context).byContinuingYouAreAgreeingToOur,
      onPrivacyPolicyOnTap: controller.onClickPrivacyPolicy,
      onUseCompanyServerOnTap: controller.handleUseCompanyServer,
    );
  }
}