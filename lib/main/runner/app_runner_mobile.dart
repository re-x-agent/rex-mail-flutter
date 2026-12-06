import 'package:core/utils/config/env_loader.dart';
import 'package:core/utils/logging/formatters/mobile_console_formatter.dart';
import 'package:tmail_ui_user/main/runner/app_runner_base.dart';
import 'package:tmail_ui_user/main/utils/app_config.dart';

Future<void> runAppWithMonitoring(Future<void> Function() runTmail) async {
  registerLogHandlers(formatter: const MobileConsoleFormatter());

  await runAppGuarded(() async {
    await EnvLoader.loadEnvFile();
    await AppConfig.loadIdpServer();

    await runTmail();
  });
}
