import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'dart:async';

import 'app/app.dart';
import 'core/diagnostics/error_log.dart';
import 'core/lock/secure_window.dart';
import 'core/time/time_format.dart';
import 'features/reminders/reminders_routes.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  ErrorLog.instance.install();
  useWesternDigits();
  final container = ProviderContainer();
  runApp(
    UncontrolledProviderScope(container: container, child: const MouidApp()),
  );
  unawaited(initReminders(container));
  resyncOnLocaleChange(container);
  resyncOnLockChange(container);
  syncSecureWindow(container);
  resyncOnResume(container);
}
