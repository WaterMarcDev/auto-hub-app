import 'dart:async';

import 'package:auto_hub_app/features/settings/data/datasources/settings_remote_datasource.dart';
import 'package:auto_hub_app/features/settings/domain/models/app_settings.dart';
import 'package:auto_hub_app/injection.dart';
import 'package:auto_hub_app/main.dart';
import 'package:injectable/injectable.dart';

@lazySingleton
class SettingsRepository {
  @factoryMethod
  SettingsRepository.withDatasource(this._datasource);

  factory SettingsRepository() => getIt<SettingsRepository>();
  static SettingsRepository get instance => getIt<SettingsRepository>();

  final SettingsRemoteDatasource _datasource;

  AppSettings _settings = const AppSettings();

  final _settingsController = StreamController<AppSettings>.broadcast();
  Stream<AppSettings> get settingsStream => _settingsController.stream;
  AppSettings get currentSettings => _settings;

  void _updateSettings(AppSettings newSettings) {
    _settings = newSettings;
    _settingsController.add(_settings);
  }

  Future<void> _persistSetting(
    AppSettings Function(AppSettings current) updater,
    Map<String, dynamic> payload,
  ) async {
    final previous = _settings;
    _updateSettings(updater(previous));
    try {
      await _datasource.updateSettings(payload);
    } catch (e) {
      _updateSettings(previous);
      logger.w('Failed to update settings ($payload): $e');
    }
  }

  Future<void> fetchSettings() async {
    try {
      final remote = await _datasource.getSettings();
      _updateSettings(remote);
    } catch (e) {
      logger.w('Failed to fetch settings: $e');
    }
  }

  Future<void> updatePushNotifications(bool value) => _persistSetting(
        (s) => s.copyWith(pushNotifications: value),
        {'pushNotifications': value},
      );

  Future<void> updateEmailNotifications(bool value) => _persistSetting(
        (s) => s.copyWith(emailNotifications: value),
        {'emailNotifications': value},
      );

  Future<void> updatePriceDropAlerts(bool value) => _persistSetting(
        (s) => s.copyWith(priceDropAlerts: value),
        {'priceDropAlerts': value},
      );

  Future<void> updateOrderUpdates(bool value) => _persistSetting(
        (s) => s.copyWith(orderUpdates: value),
        {'orderUpdates': value},
      );

  Future<void> updateChatMessages(bool value) => _persistSetting(
        (s) => s.copyWith(chatMessages: value),
        {'chatMessages': value},
      );

  Future<void> updateNotificationSounds(bool value) => _persistSetting(
        (s) => s.copyWith(notificationSounds: value),
        {'notificationSounds': value},
      );

  Future<void> updateVibration(bool value) => _persistSetting(
        (s) => s.copyWith(vibration: value),
        {'vibration': value},
      );

  Future<void> updateDarkMode(bool value) => _persistSetting(
        (s) => s.copyWith(darkMode: value),
        {'darkMode': value},
      );

  Future<void> updateAutoDistanceUnit(bool value) => _persistSetting(
        (s) => s.copyWith(autoDistanceUnit: value),
        {'autoDistanceUnit': value},
      );

  Future<void> updateLanguage(String language, String flag) => _persistSetting(
        (s) => s.copyWith(
          selectedLanguage: language,
          selectedLanguageFlag: flag,
        ),
        {'selectedLanguage': language},
      );

  Future<List<Map<String, dynamic>>> getLanguages() async {
    try {
      return await _datasource.getLanguages();
    } catch (e) {
      logger.w('Failed to load languages: $e');
      return const <Map<String, dynamic>>[];
    }
  }

  Future<void> clearCache() async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    _updateSettings(_settings.copyWith(cacheSizeMb: 0));
  }

  Future<void> clearSearchHistory() async {
    await _datasource.clearSearchHistory();
  }

  Future<void> requestAccountDeletion() async {
    await _datasource.requestAccountDeletion(
      reason: 'user_request',
      confirmationText: 'DELETE',
    );
  }

  void dispose() {
    _settingsController.close();
  }
}
