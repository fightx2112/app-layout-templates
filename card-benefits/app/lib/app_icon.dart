import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Home screen icons. The native side is in MainActivity.kt and
/// AppDelegate.swift.
enum AppIconChoice {
  classic('Black & Gold'),
  gold('Solid Gold'),
  emerald('Emerald'),
  midnight('Midnight'),
  ivory('Ivory');

  const AppIconChoice(this.label);
  final String label;
  String get asset => 'assets/icons/$name.png';
}

class AppIcons {
  static const _channel = MethodChannel('credvo/app_icon');

  static bool get supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.android);

  static Future<AppIconChoice> current() async {
    try {
      final name = await _channel.invokeMethod<String>('current');
      return AppIconChoice.values.asNameMap()[name] ?? AppIconChoice.classic;
    } on PlatformException {
      return AppIconChoice.classic;
    } on MissingPluginException {
      return AppIconChoice.classic;
    }
  }

  /// Returns false if the phone refused the change.
  static Future<bool> set(AppIconChoice icon) async {
    try {
      await _channel.invokeMethod<void>('set', icon.name);
      return true;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}
