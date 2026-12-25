import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:quoin/src/app/app.dart';
import 'package:quoin/src/app/dependencies.dart';
import 'package:quoin/src/app/licenses.dart';
import 'package:quoin/src/app/startup/bar_style.dart';
import 'package:quoin/src/app/startup/error_report.dart';
import 'package:quoin/src/app/startup/startup.dart';
import 'package:quoin/src/app/startup/startup_gate.dart';
import 'package:quoin/src/ui/organisms/quoin_bar_surface.dart';

void main() {
  final binding = WidgetsFlutterBinding.ensureInitialized();
  final log = ErrorLog()..install();
  registerLicenses();
  binding.deferFirstFrame();
  runApp(
    StartupGate(
      startup: Startup(StartupSteps.device(reportedErrors: () => log.count)),
      log: log,
      showFirstFrame: binding.allowFirstFrame,
      app: (ready) => ProviderScope(
        overrides: [
          ...dependencies(
            ready.preferences,
            ready.database,
            ready.prices,
            ready.support,
          ),
          startupEnvironmentProvider.overrideWithValue(ready.environment),
        ],
        child: QuoinGlass.wrap(
          enabled: ready.environment.glassReady,
          child: const QuoinApp(),
        ),
      ),
    ),
  );
}
