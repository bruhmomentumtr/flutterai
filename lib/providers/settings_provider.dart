// Default location: lib/providers/settings_provider.dart
// Provider to manage application settings

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../settingsvariables/default_settings_variables.dart';
import '../languages/languages.dart';

// SharedPreferences keys
const String _themeModeKey = 'themeMode';
const String _apiKeyKey = 'apiKey';
const String _showRawFormatKey = 'showRawFormat';
const String _temperatureKey = 'temperature';
const String _maxTokensKey = 'maxTokens';
const String _systemPromptKey = 'systemPrompt';
const String _useDynamicColorsKey = 'useDynamicColors';
const String _reasoningEffortKey = 'reasoningEffort';

class SettingsProvider extends ChangeNotifier {
  // Theme mode
  ThemeMode _themeMode = ThemeMode.system;
  // API key
  String _apiKey = '';
  // Show raw format (disable markdown/LaTeX rendering)
  bool _showRawFormat = false;
  // Material You dynamic colors
  bool _useDynamicColors = true;

  // Common chat settings
  double _temperature = defaultTemperature;
  int _maxTokens = defaultMaxTokens;
  String _systemPrompt = defaultSystemPrompt;

  // Reasoning effort for supporting models (o1/o3/GPT-5 etc.)
  // Stored as string: 'none' | 'low' | 'medium' | 'high'
  String _reasoningEffort = 'none';

  // Getters
  ThemeMode get themeMode => _themeMode;
  String get apiKey => _apiKey;
  bool get isDarkMode => _themeMode == ThemeMode.dark;
  bool get hasApiKey => _apiKey.isNotEmpty;
  bool get showRawFormat => _showRawFormat;
  bool get useDynamicColors => _useDynamicColors;

  // Chat settings getters
  double get temperature => _temperature;
  int get maxTokens => _maxTokens;
  String get systemPrompt => _systemPrompt;

  // Reasoning effort getter. Returns null when 'none' so it can be omitted
  // from API requests for models that don't support it.
  String? get reasoningEffort {
    if (_reasoningEffort == 'none' || _reasoningEffort.isEmpty) return null;
    return _reasoningEffort;
  }

  /// Raw string value used for persistence (one of 'none', 'low', 'medium', 'high').
  String get rawReasoningEffort => _reasoningEffort;

  // Load settings from SharedPreferences
  Future<void> loadSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // Load theme mode
      final themeModeString = prefs.getString(_themeModeKey) ?? 'system';
      _themeMode = _getThemeModeFromString(themeModeString);

      // Load API key
      _apiKey = (prefs.getString(_apiKeyKey) ?? '').trim();

      // Load show raw format option
      _showRawFormat = prefs.getBool(_showRawFormatKey) ?? false;

      // Load dynamic colors setting
      _useDynamicColors = prefs.getBool(_useDynamicColorsKey) ?? true;

      // Load chat settings (clamped to valid ranges)
      _temperature =
          (prefs.getDouble(_temperatureKey) ?? defaultTemperature).clamp(0.0, 2.0);
      final storedMaxTokens = prefs.getInt(_maxTokensKey) ?? defaultMaxTokens;
      _maxTokens = storedMaxTokens > 0 ? storedMaxTokens : defaultMaxTokens;
      _systemPrompt = prefs.getString(_systemPromptKey) ?? defaultSystemPrompt;

      // Load reasoning effort
      const allowedReasoning = {'none', 'low', 'medium', 'high'};
      final storedReasoning = prefs.getString(_reasoningEffortKey) ?? 'none';
      _reasoningEffort =
          allowedReasoning.contains(storedReasoning) ? storedReasoning : 'none';

      notifyListeners();
    } catch (e) {
      debugPrint('${Languages.msgErrorLoadingSettings} $e');
    }
  }

  // Save all settings to SharedPreferences
  Future<void> _saveSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // Save theme mode
      await prefs.setString(_themeModeKey, _themeMode.name);

      // Save API key
      await prefs.setString(_apiKeyKey, _apiKey);

      // Save show raw format option
      await prefs.setBool(_showRawFormatKey, _showRawFormat);

      // Save dynamic colors setting
      await prefs.setBool(_useDynamicColorsKey, _useDynamicColors);

      // Save chat settings
      await prefs.setDouble(_temperatureKey, _temperature);
      await prefs.setInt(_maxTokensKey, _maxTokens);
      await prefs.setString(_systemPromptKey, _systemPrompt);

      // Save reasoning effort
      await prefs.setString(_reasoningEffortKey, _reasoningEffort);
    } catch (e) {
      debugPrint('${Languages.msgErrorSavingSettings} $e');
    }
  }

  /// Atomically update multiple settings and persist once.
  Future<void> updateSettings({
    String? apiKey,
    bool? showRawFormat,
    double? temperature,
    int? maxTokens,
    String? systemPrompt,
    String? reasoningEffort,
  }) async {
    if (apiKey != null) _apiKey = apiKey.trim();
    if (showRawFormat != null) _showRawFormat = showRawFormat;
    if (temperature != null) _temperature = temperature.clamp(0.0, 2.0);
    if (maxTokens != null && maxTokens > 0) _maxTokens = maxTokens;
    if (systemPrompt != null) _systemPrompt = systemPrompt;
    if (reasoningEffort != null) {
      const allowed = {'none', 'low', 'medium', 'high'};
      if (allowed.contains(reasoningEffort)) {
        _reasoningEffort = reasoningEffort;
      }
    }
    await _saveSettings();
    notifyListeners();
  }

  /// Atomically reset settings back to defaults.
  Future<void> resetToDefaults() async {
    _apiKey = '';
    _showRawFormat = false;
    _temperature = defaultTemperature;
    _maxTokens = defaultMaxTokens;
    _systemPrompt = defaultSystemPrompt;
    _reasoningEffort = 'none';
    await _saveSettings();
    notifyListeners();
  }

  // Set API key
  Future<void> setApiKey(String apiKey) async {
    _apiKey = apiKey.trim();
    await _saveSettings();
    notifyListeners();
  }

  // Set theme mode
  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    await _saveSettings();
    notifyListeners();
  }

  // Set show raw format option
  Future<void> setShowRawFormat(bool showRaw) async {
    _showRawFormat = showRaw;
    await _saveSettings();
    notifyListeners();
  }

  // Set dynamic colors option
  Future<void> setUseDynamicColors(bool value) async {
    _useDynamicColors = value;
    await _saveSettings();
    notifyListeners();
  }

  // Set temperature
  Future<void> setTemperature(double value) async {
    _temperature = value.clamp(0.0, 2.0);
    await _saveSettings();
    notifyListeners();
  }

  // Set maximum tokens
  Future<void> setMaxTokens(int value) async {
    if (value <= 0) return;
    _maxTokens = value;
    await _saveSettings();
    notifyListeners();
  }

  // Set system prompt
  Future<void> setSystemPrompt(String value) async {
    _systemPrompt = value;
    await _saveSettings();
    notifyListeners();
  }

  // Set reasoning effort (one of 'none', 'low', 'medium', 'high')
  Future<void> setReasoningEffort(String value) async {
    const allowed = {'none', 'low', 'medium', 'high'};
    if (!allowed.contains(value)) return;
    _reasoningEffort = value;
    await _saveSettings();
    notifyListeners();
  }

  // Helper to convert string to ThemeMode
  ThemeMode _getThemeModeFromString(String value) {
    switch (value) {
      case 'dark':
        return ThemeMode.dark;
      case 'light':
        return ThemeMode.light;
      default:
        return ThemeMode.system;
    }
  }
}
