import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/app_settings.dart';
import '../../domain/repositories/settings_repository.dart';
import '../../data/repositories_impl/settings_repository_impl.dart';

final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  return SettingsRepositoryImpl();
});

class SettingsNotifier extends StateNotifier<AppSettings> {
  final SettingsRepository _repository;

  SettingsNotifier(this._repository) : super(const AppSettings()) {
    loadSettings();
  }

  Future<void> loadSettings() async {
    final settings = await _repository.getSettings();
    state = settings;
  }

  Future<void> updateSettings(AppSettings newSettings) async {
    await _repository.saveSettings(newSettings);
    state = newSettings;
  }

  Future<void> setLocale(String locale) async {
    final updated = state.copyWith(locale: locale);
    await updateSettings(updated);
  }

  Future<void> toggleTheme() async {
    final updated = state.copyWith(isDarkTheme: !state.isDarkTheme);
    await updateSettings(updated);
  }
}

final settingsProvider = StateNotifierProvider<SettingsNotifier, AppSettings>((ref) {
  final repository = ref.watch(settingsRepositoryProvider);
  return SettingsNotifier(repository);
});
