import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../settings/data/preferences_service.dart';
import '../../data/notification_service.dart';

final notificationSettingsProvider = StateNotifierProvider<
    NotificationSettingsController, NotificationSettingsState>((ref) {
  return NotificationSettingsController(
    ref.watch(preferencesServiceProvider),
    ref.watch(notificationServiceProvider),
  );
});

class NotificationSettingsState {
  const NotificationSettingsState({
    required this.enabled,
    required this.time,
    this.isSaving = false,
  });

  final bool enabled;
  final TimeOfDay time;
  final bool isSaving;

  NotificationSettingsState copyWith({
    bool? enabled,
    TimeOfDay? time,
    bool? isSaving,
  }) {
    return NotificationSettingsState(
      enabled: enabled ?? this.enabled,
      time: time ?? this.time,
      isSaving: isSaving ?? this.isSaving,
    );
  }
}

class NotificationSettingsController
    extends StateNotifier<NotificationSettingsState> {
  NotificationSettingsController(this._preferences, this._notifications)
      : super(
          NotificationSettingsState(
            enabled: _preferences.getRemindersEnabled(),
            time: _preferences.getReminderTime(),
          ),
        );

  final PreferencesService _preferences;
  final NotificationService _notifications;

  Future<void> setEnabled(bool enabled) async {
    state = state.copyWith(enabled: enabled, isSaving: true);
    await _preferences.setRemindersEnabled(enabled);
    if (enabled) {
      await _notifications.scheduleDailyReminder(state.time);
    } else {
      await _notifications.cancelDailyReminder();
    }
    state = state.copyWith(isSaving: false);
  }

  Future<void> setTime(TimeOfDay time) async {
    state = state.copyWith(time: time, isSaving: true);
    await _preferences.setReminderTime(time);
    if (state.enabled) {
      await _notifications.scheduleDailyReminder(time);
    }
    state = state.copyWith(isSaving: false);
  }
}
