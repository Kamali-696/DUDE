import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' show ThemeMode;

import '../../../core/database/database_provider.dart';
import '../data/settings_repository.dart';

/// Repository provider backed by the shared [appDatabaseProvider].
final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  return SettingsRepository(ref.watch(appDatabaseProvider));
});

/// Async notifier loading and persisting [AppSettings] in Drift.
class AppSettingsNotifier extends AsyncNotifier<AppSettings> {
  @override
  Future<AppSettings> build() {
    return ref.watch(settingsRepositoryProvider).load();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    await ref.read(settingsRepositoryProvider).setThemeMode(mode);
    final current = state.asData?.value ?? const AppSettings();
    state = AsyncValue.data(current.copyWith(themeMode: mode));
  }

  Future<void> setMinAttendanceThreshold(double value) async {
    await ref.read(settingsRepositoryProvider).setMinAttendanceThreshold(value);
    final current = state.asData?.value ?? const AppSettings();
    state = AsyncValue.data(current.copyWith(minAttendanceThreshold: value));
  }

  Future<void> setMorningBriefingTime({
    required int hour,
    required int minute,
  }) async {
    await ref
        .read(settingsRepositoryProvider)
        .setMorningBriefingTime(hour: hour, minute: minute);
    final current = state.asData?.value ?? const AppSettings();
    state = AsyncValue.data(
      current.copyWith(
        morningBriefingHour: hour,
        morningBriefingMinute: minute,
      ),
    );
  }

  Future<void> setNotificationsEnabled(bool enabled) async {
    await ref
        .read(settingsRepositoryProvider)
        .setBool(SettingsKeys.notificationsEnabled, enabled);
    final current = state.asData?.value ?? const AppSettings();
    state = AsyncValue.data(current.copyWith(notificationsEnabled: enabled));
  }

  Future<void> setMorningBriefingEnabled(bool enabled) async {
    await ref
        .read(settingsRepositoryProvider)
        .setBool(SettingsKeys.morningBriefingEnabled, enabled);
    final current = state.asData?.value ?? const AppSettings();
    state = AsyncValue.data(current.copyWith(morningBriefingEnabled: enabled));
  }

  Future<void> setBriefingIncludeSchedule(bool include) async {
    await ref
        .read(settingsRepositoryProvider)
        .setBool(SettingsKeys.briefingIncludeSchedule, include);
    final current = state.asData?.value ?? const AppSettings();
    state = AsyncValue.data(current.copyWith(briefingIncludeSchedule: include));
  }

  Future<void> setBriefingIncludeTasks(bool include) async {
    await ref
        .read(settingsRepositoryProvider)
        .setBool(SettingsKeys.briefingIncludeTasks, include);
    final current = state.asData?.value ?? const AppSettings();
    state = AsyncValue.data(current.copyWith(briefingIncludeTasks: include));
  }

  Future<void> setBriefingIncludeAttendance(bool include) async {
    await ref
        .read(settingsRepositoryProvider)
        .setBool(SettingsKeys.briefingIncludeAttendance, include);
    final current = state.asData?.value ?? const AppSettings();
    state = AsyncValue.data(
      current.copyWith(briefingIncludeAttendance: include),
    );
  }

  Future<void> setBriefingIncludeMotivation(bool include) async {
    await ref
        .read(settingsRepositoryProvider)
        .setBool(SettingsKeys.briefingIncludeMotivation, include);
    final current = state.asData?.value ?? const AppSettings();
    state = AsyncValue.data(
      current.copyWith(briefingIncludeMotivation: include),
    );
  }
}

final appSettingsProvider =
    AsyncNotifierProvider<AppSettingsNotifier, AppSettings>(
      AppSettingsNotifier.new,
    );

/// Chosen appearance (follows the phone while settings are still loading).
final themeModeProvider = Provider<ThemeMode>((ref) {
  return ref.watch(appSettingsProvider).value?.themeMode ?? ThemeMode.system;
});

/// Convenience synchronous selector for the global minimum attendance target
/// (defaults to `75.0` while settings are still loading).
final minAttendanceThresholdProvider = Provider<double>((ref) {
  return ref.watch(appSettingsProvider).asData?.value.minAttendanceThreshold ??
      75.0;
});
