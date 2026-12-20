import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/settings.dart';

/// Hides the app from screenshots and the recent-apps thumbnail
/// (Android FLAG_SECURE). Does nothing on other platforms.
abstract class SecureWindow {
  Future<void> setSecure(bool secure);
}

class ChannelSecureWindow implements SecureWindow {
  const ChannelSecureWindow();

  static const _channel = MethodChannel('muied/secure_window');

  @override
  Future<void> setSecure(bool secure) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _channel.invokeMethod<void>('setSecure', secure);
    } on MissingPluginException {
      // Not registered (tests, add-to-app): nothing to hide.
    } on PlatformException {
      // The window is gone; the next call applies the flag again.
    }
  }
}

final secureWindowProvider = Provider<SecureWindow>(
  (ref) => const ChannelSecureWindow(),
);

/// Keeps FLAG_SECURE in step with the app lock setting, starting with the
/// stored value. Returns a function that stops it.
void Function() syncSecureWindow(ProviderContainer container) {
  final sub = container.listen<bool>(
    settingsProvider.select((s) => s.value?.lockEnabled ?? false),
    (prev, next) {
      if (prev == next) return;
      container.read(secureWindowProvider).setSecure(next);
    },
    fireImmediately: true,
  );
  return sub.close;
}
