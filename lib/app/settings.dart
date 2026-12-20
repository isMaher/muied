import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppSettings {
  const AppSettings({
    this.locale,
    this.themeMode = ThemeMode.system,
    this.onboarded = false,
    this.lockEnabled = false,
    this.aiEndpoint = '',
    this.aiModel = defaultAiModel,
    this.showHijri,
  });

  static const defaultAiModel = 'medgemma';

  /// null means follow the system language.
  final Locale? locale;
  final ThemeMode themeMode;
  final bool onboarded;
  final bool lockEnabled;
  final String aiEndpoint;
  final String aiModel;

  /// null means the default: on when the app is in Arabic.
  final bool? showHijri;

  AppSettings copyWith({
    Locale? locale,
    bool clearLocale = false,
    ThemeMode? themeMode,
    bool? onboarded,
    bool? lockEnabled,
    String? aiEndpoint,
    String? aiModel,
    bool? showHijri,
  }) =>
      AppSettings(
        locale: clearLocale ? null : (locale ?? this.locale),
        themeMode: themeMode ?? this.themeMode,
        onboarded: onboarded ?? this.onboarded,
        lockEnabled: lockEnabled ?? this.lockEnabled,
        aiEndpoint: aiEndpoint ?? this.aiEndpoint,
        aiModel: aiModel ?? this.aiModel,
        showHijri: showHijri ?? this.showHijri,
      );
}

class SettingsNotifier extends AsyncNotifier<AppSettings> {
  static const _kLocale = 'locale';
  static const _kTheme = 'themeMode';
  static const _kOnboarded = 'onboarded';
  static const _kLock = 'lockEnabled';
  static const _kAiEndpoint = 'aiEndpoint';
  static const _kAiModel = 'aiModel';
  static const _kShowHijri = 'showHijri';

  late SharedPreferences _prefs;

  @override
  Future<AppSettings> build() async {
    _prefs = await SharedPreferences.getInstance();
    final code = _prefs.getString(_kLocale);
    final theme = _prefs.getString(_kTheme);
    return AppSettings(
      locale: code == null ? null : Locale(code),
      themeMode: ThemeMode.values.firstWhere(
        (m) => m.name == theme,
        orElse: () => ThemeMode.system,
      ),
      onboarded: _prefs.getBool(_kOnboarded) ?? false,
      lockEnabled: _prefs.getBool(_kLock) ?? false,
      aiEndpoint: _prefs.getString(_kAiEndpoint) ?? '',
      aiModel: _prefs.getString(_kAiModel) ?? AppSettings.defaultAiModel,
      showHijri: _prefs.getBool(_kShowHijri),
    );
  }

  AppSettings get _current => state.requireValue;

  Future<void> setLocale(Locale? locale) async {
    if (locale == null) {
      await _prefs.remove(_kLocale);
    } else {
      await _prefs.setString(_kLocale, locale.languageCode);
    }
    state = AsyncData(_current.copyWith(
      locale: locale,
      clearLocale: locale == null,
    ));
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    await _prefs.setString(_kTheme, mode.name);
    state = AsyncData(_current.copyWith(themeMode: mode));
  }

  Future<void> completeOnboarding() async {
    await _prefs.setBool(_kOnboarded, true);
    state = AsyncData(_current.copyWith(onboarded: true));
  }

  Future<void> setLockEnabled(bool value) async {
    await _prefs.setBool(_kLock, value);
    state = AsyncData(_current.copyWith(lockEnabled: value));
  }

  Future<void> setAi(String endpoint, String model) async {
    final e = endpoint.trim();
    final m = model.trim().isEmpty ? AppSettings.defaultAiModel : model.trim();
    await _prefs.setString(_kAiEndpoint, e);
    await _prefs.setString(_kAiModel, m);
    state = AsyncData(_current.copyWith(aiEndpoint: e, aiModel: m));
  }

  Future<void> setShowHijri(bool value) async {
    await _prefs.setBool(_kShowHijri, value);
    state = AsyncData(_current.copyWith(showHijri: value));
  }
}

final settingsProvider =
    AsyncNotifierProvider<SettingsNotifier, AppSettings>(SettingsNotifier.new);
