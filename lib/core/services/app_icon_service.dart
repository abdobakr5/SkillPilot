import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum AppIconOption {
  blue(
    keyName: 'blue',
    title: 'Classic Blue',
    subtitle: 'Electric blue background with crisp white mark',
    backgroundColor: Color(0xFF0B57D0),
    assetPath: 'assets/images/logo_mark_white.png',
  ),
  light(
    keyName: 'light',
    title: 'Light Minimal',
    subtitle: 'Clean white badge with gradient S-arrow',
    backgroundColor: Colors.white,
    assetPath: 'assets/images/logo_mark.png',
  ),
  dark(
    keyName: 'dark',
    title: 'Dark Navy',
    subtitle: 'Matches SkillPilot dark-navy theme',
    backgroundColor: Color(0xFF0B1220),
    assetPath: 'assets/images/logo_mark.png',
  );

  final String keyName;
  final String title;
  final String subtitle;
  final Color backgroundColor;
  final String assetPath;

  const AppIconOption({
    required this.keyName,
    required this.title,
    required this.subtitle,
    required this.backgroundColor,
    required this.assetPath,
  });

  static AppIconOption fromKey(String? key) {
    return AppIconOption.values.firstWhere(
      (e) => e.keyName == key,
      orElse: () => AppIconOption.blue,
    );
  }
}

class AppIconService {
  AppIconService._();

  static const MethodChannel _channel =
      MethodChannel('com.example.skillpilot/app_icon');
  static const String _prefKey = 'selected_app_icon';

  static Future<AppIconOption> getCurrentIcon() async {
    try {
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
        final key = await _channel.invokeMethod<String>('getAppIcon');
        return AppIconOption.fromKey(key);
      }
    } catch (_) {
      // Fallback to SharedPreferences if platform channel is unavailable
    }
    final prefs = await SharedPreferences.getInstance();
    return AppIconOption.fromKey(prefs.getString(_prefKey));
  }

  static Future<bool> setAppIcon(AppIconOption option) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefKey, option.keyName);

    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      try {
        final ok = await _channel.invokeMethod<bool>(
          'setAppIcon',
          {'icon': option.keyName},
        );
        return ok ?? false;
      } catch (_) {
        return false;
      }
    }
    return true;
  }
}
