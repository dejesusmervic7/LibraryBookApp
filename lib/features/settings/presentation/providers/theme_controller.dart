import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/preferences_service.dart';

final themeControllerProvider =
    StateNotifierProvider<ThemeController, ThemeMode>((ref) {
  return ThemeController(ref.watch(preferencesServiceProvider));
});

class ThemeController extends StateNotifier<ThemeMode> {
  ThemeController(this._preferences) : super(_preferences.getThemeMode());

  final PreferencesService _preferences;

  Future<void> setThemeMode(ThemeMode mode) async {
    state = mode;
    await _preferences.setThemeMode(mode);
  }
}
