import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Calls into `MainActivity.kt`. Every call is safe where the Android side is
/// missing (tests, other platforms).
class DudePlatform {
  const DudePlatform();

  static const _channel = MethodChannel('dude/platform');

  Future<T?> _call<T>(String method, [Object? argument]) async {
    try {
      return await _channel.invokeMethod<T>(method, argument);
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  /// The phone's time zone name, such as `Asia/Kolkata`.
  Future<String?> timeZone() => _call<String>('timeZone');
}

final dudePlatformProvider = Provider<DudePlatform>(
  (ref) => const DudePlatform(),
);
