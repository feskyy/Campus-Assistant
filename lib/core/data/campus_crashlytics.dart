import 'dart:async';

import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

Future<void> configureCampusCrashlytics() async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
  const enabled = bool.fromEnvironment('CRASHLYTICS_ENABLED') && kReleaseMode;
  try {
    final crashlytics = FirebaseCrashlytics.instance;
    await crashlytics.setCrashlyticsCollectionEnabled(enabled);
    if (!enabled) return;

    final previousFlutterHandler = FlutterError.onError;
    FlutterError.onError = (details) {
      previousFlutterHandler?.call(details);
      unawaited(_record(() => crashlytics.recordFlutterFatalError(details)));
    };
    final dispatcher = PlatformDispatcher.instance;
    final previousPlatformHandler = dispatcher.onError;
    dispatcher.onError = (error, stack) {
      unawaited(
        _record(() => crashlytics.recordError(error, stack, fatal: true)),
      );
      return previousPlatformHandler?.call(error, stack) ?? false;
    };
  } catch (_) {
    // Telemetry initialization must not block or break startup.
  }
}

Future<void> _record(Future<void> Function() send) async {
  try {
    await send();
  } catch (_) {
    // Reporting failures must not re-enter the error handlers.
  }
}
