import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../more/about_page.dart' show appVersionProvider;

/// Where feedback emails go. Empty hides the Email option until the owner
/// fills it in.
const feedbackEmail = '';

/// Public repository: issues and stars.
const repoUrl = 'https://github.com/isMaher/muied';

/// What a feedback message carries: app and device facts only, never health
/// data.
class FeedbackInfo {
  const FeedbackInfo({
    required this.appVersion,
    required this.os,
    required this.osVersion,
    required this.device,
    required this.locale,
  });

  final String appVersion;
  final String os;
  final String osVersion;
  final String device;
  final String locale;

  /// The lines the user sees and that get sent, in a fixed English layout so
  /// the owner can read every report the same way.
  String get details =>
      'App version: $appVersion\n'
      'OS: $os $osVersion\n'
      'Device: $device\n'
      'Language: $locale';

  String subject() => 'Muied feedback ($appVersion)';

  /// Body with an empty space on top for the user's own words.
  String body(String prompt) => '$prompt\n\n\n\n---\n$details\n';

  Uri mailto(String to, String prompt) => Uri(
    scheme: 'mailto',
    path: to,
    // Uri's queryParameters encode spaces as '+', which mail apps show
    // as-is; build the query by hand with %20 instead.
    query:
        'subject=${Uri.encodeComponent(subject())}'
        '&body=${Uri.encodeComponent(body(prompt))}',
  );

  Uri githubIssue(String prompt) => Uri.parse(
    '$repoUrl/issues/new'
    '?title=${Uri.encodeComponent(subject())}'
    '&body=${Uri.encodeComponent(body(prompt))}',
  );
}

/// Reads the app and device facts. Overridden in tests.
final feedbackInfoProvider = FutureProvider.family<FeedbackInfo, String>((
  ref,
  locale,
) async {
  var os = Platform.operatingSystem;
  var osVersion = '';
  var device = 'unknown';
  try {
    final plugin = DeviceInfoPlugin();
    if (Platform.isAndroid) {
      final a = await plugin.androidInfo;
      os = 'Android';
      osVersion = '${a.version.release} (SDK ${a.version.sdkInt})';
      device = '${a.manufacturer} ${a.model}';
    } else if (Platform.isIOS) {
      final i = await plugin.iosInfo;
      os = i.systemName;
      osVersion = i.systemVersion;
      device = i.modelName.isNotEmpty ? i.modelName : i.utsname.machine;
    }
  } catch (_) {
    // Keep the defaults: feedback should still work without device facts.
  }
  return FeedbackInfo(
    appVersion: await ref.watch(appVersionProvider.future) ?? 'unknown',
    os: os,
    osVersion: osVersion,
    device: device,
    locale: locale,
  );
});
