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

  /// Stores the widget's contents and redraws every widget on the home screen.
  Future<void> updateWidget(String json) => _call<void>('updateWidget', json);

  /// Asks the launcher to add the widget. `false` when it can't.
  Future<bool> pinWidget() async => await _call<bool>('pinWidget') ?? false;

  /// The screen a widget tap asked for, returned once.
  Future<String?> takeRoute() => _call<String>('takeRoute');
}

final dudePlatformProvider = Provider<DudePlatform>(
  (ref) => const DudePlatform(),
);
