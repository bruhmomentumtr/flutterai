// Default location: lib/providers/bot_provider.dart
// Provider to manage bot configurations

import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/bot.dart';
import '../settingsvariables/default_settings_variables.dart';
import '../languages/languages.dart';

class BotProvider extends ChangeNotifier {
  List<Bot> _bots = [];
  List<Bot> _catalogModels = [];
  bool _isLoading = false;
  String? _error;

  /// User's curated bot list (default bots + user-created bots).
  List<Bot> get bots => _bots;

  /// Full OpenRouter model catalog fetched from the API (used when adding/editing bots).
  List<Bot> get catalogModels => List.unmodifiable(_catalogModels);

  bool get isLoading => _isLoading;
  String? get error => _error;

  static const String _botsKey = 'saved_bots';
  static const String _curatedMigrationKey = 'bots_migrated_curated_v1';

  Future<void>? _loadFuture;

  BotProvider({bool autoLoad = true}) {
    if (autoLoad) {
      _loadFuture = _loadBots();
    }
  }

  Future<void> initializeBots() async {
    _loadFuture ??= _loadBots();
    await _loadFuture;
  }

  /// Identifies entries that were previously auto-dumped from OpenRouter's
  /// `/models` endpoint rather than created by the user or `defaultBots`.
  bool _isAutoDumpedApiModel(Bot bot) {
    return bot.id == bot.model &&
        bot.id.contains('/') &&
        (bot.systemPrompt == null || bot.systemPrompt!.trim().isEmpty) &&
        bot.temperature == null &&
        bot.maxTokens == null;
  }

  // Load saved bots from SharedPreferences or use default bots
  Future<void> _loadBots() async {
    _isLoading = true;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      final botsJson = prefs.getStringList(_botsKey);

      if (botsJson != null && botsJson.isNotEmpty) {
        _bots = botsJson.map((jsonStr) {
          final Map<String, dynamic> json = jsonDecode(jsonStr);
          return Bot.fromJson(json);
        }).toList();

        // One-time cleanup: remove hundreds of API models that older builds
        // automatically dumped into the user's bot list while preserving all
        // default bots and user-customized bots.
        final migrated = prefs.getBool(_curatedMigrationKey) ?? false;
        if (!migrated) {
          final hadAutoDumped = _bots.any(_isAutoDumpedApiModel);
          if (hadAutoDumped) {
            _bots = _bots.where((b) => !_isAutoDumpedApiModel(b)).toList();
            if (_bots.isEmpty) {
              _bots = List.from(defaultBots);
            }
            await _saveBotsToPrefs();
          }
          await prefs.setBool(_curatedMigrationKey, true);
        }
      } else {
        _bots = List.from(defaultBots);
        await _saveBotsToPrefs();
        await prefs.setBool(_curatedMigrationKey, true);
      }
    } catch (e) {
      _error = '${Languages.msgErrorLoadingBots}: $e';
      _bots = List.from(defaultBots);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Save current bots list to SharedPreferences
  Future<void> _saveBotsToPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final botsJson = _bots.map((bot) => jsonEncode(bot.toJson())).toList();
      await prefs.setStringList(_botsKey, botsJson);
    } catch (e) {
      _error = '${Languages.msgErrorSavingBots}: $e';
      notifyListeners();
    }
  }

  // Add a new bot to the user's curated list
  Future<void> addBot(Bot bot) async {
    _bots.add(bot);
    await _saveBotsToPrefs();
    notifyListeners();
  }

  // Update an existing bot
  Future<void> updateBot(Bot updatedBot) async {
    final index = _bots.indexWhere((b) => b.id == updatedBot.id);
    if (index != -1) {
      _bots[index] = updatedBot;
      await _saveBotsToPrefs();
      notifyListeners();
    }
  }

  // Restore default curated bots list
  Future<void> resetToDefaultBots() async {
    final priceMap = <String, Bot>{
      for (final m in _catalogModels) m.model: m,
    };
    _bots = defaultBots.map((bot) {
      final catalogMatch = priceMap[bot.model];
      if (catalogMatch == null) return bot;
      return bot.copyWith(
        promptPrice: catalogMatch.promptPrice,
        completionPrice: catalogMatch.completionPrice,
      );
    }).toList();
    await _saveBotsToPrefs();
    notifyListeners();
  }

  // Apply pricing updates from API and cache catalog models for the bot editor
  Future<void> updateBotPrices(List<Bot> updatedBotsWithPricing) async {
    await syncWithApiBots(updatedBotsWithPricing);
  }

  /// Store the latest OpenRouter model catalog in [catalogModels] (for use
  /// inside the Add/Edit Bot searchable model picker) and refresh pricing on
  /// bots that already exist in the user's curated [bots] list.
  ///
  /// Does NOT automatically add all API models into [bots].
  Future<void> syncWithApiBots(List<Bot> apiBots) async {
    if (apiBots.isEmpty) return;

    final seen = <String>{};
    _catalogModels = [
      for (final b in apiBots)
        if (b.model.trim().isNotEmpty && seen.add(b.model.trim())) b,
    ];

    final priceMap = <String, Map<String, double?>>{
      for (final b in _catalogModels)
        b.model: {'prompt': b.promptPrice, 'completion': b.completionPrice},
    };

    bool anyBotUpdated = false;
    _bots = _bots.map((bot) {
      final pricing = priceMap[bot.model];
      if (pricing == null) return bot;
      if (bot.promptPrice == pricing['prompt'] &&
          bot.completionPrice == pricing['completion']) {
        return bot;
      }
      anyBotUpdated = true;
      return bot.copyWith(
        promptPrice: pricing['prompt'],
        completionPrice: pricing['completion'],
      );
    }).toList();

    if (anyBotUpdated) {
      await _saveBotsToPrefs();
    }
    notifyListeners();
  }

  // Delete a bot
  Future<void> deleteBot(String id) async {
    _bots.removeWhere((b) => b.id == id);
    await _saveBotsToPrefs();
    notifyListeners();
  }

  // Get bot by ID
  Bot? getBotById(String id) {
    try {
      return _bots.firstWhere((b) => b.id == id);
    } catch (_) {
      return null;
    }
  }

  // Get bot by Model
  Bot? getBotByModel(String model) {
    try {
      return _bots.firstWhere((b) => b.model == model);
    } catch (_) {
      return null;
    }
  }
}
