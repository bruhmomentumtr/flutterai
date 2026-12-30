// Default location: lib/providers/chat_provider.dart
// Provider to manage chat state and markdown export

import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../models/message.dart';
import '../models/bot.dart';
import '../services/openrouter_service.dart';
import '../providers/settings_provider.dart';
import '../languages/languages.dart';

/// Convert a local [File] to a base64 data URI suitable for OpenRouter's
/// `image_url.url` field. Returns the underlying path unchanged when reading
/// the file fails so the original behaviour is preserved as a fallback.
Future<String?> _fileToBase64DataUri(File? file) async {
  if (file == null) return null;
  try {
    final bytes = await file.readAsBytes();
    if (bytes.isEmpty) return null;

    // Infer MIME type from the extension. Defaults to image/jpeg which is the
    // most common format returned by platform pickers.
    final ext = file.path.split('.').last.toLowerCase();
    final mime = switch (ext) {
      'png' => 'image/png',
      'gif' => 'image/gif',
      'webp' => 'image/webp',
      'bmp' => 'image/bmp',
      'heic' || 'heif' => 'image/heic',
      _ => 'image/jpeg',
    };

    return 'data:$mime;base64,${base64Encode(bytes)}';
  } catch (e) {
    debugPrint('Error converting image to base64: $e');
    return null;
  }
}

class ChatProvider extends ChangeNotifier {
  final OpenRouterService _openRouterService;
  final SettingsProvider _settingsProvider;
  List<Message> _messages = [];
  final Map<String, List<Message>> _sessionMessages = {};
  final List<String> _sessionOrder = [];
  String _currentSessionId = '';
  Bot? _selectedBot;
  bool _isLoading = false;
  String? _error;
  String? _preparedMessage;
  String? _lastFailedContent;
  String? _lastFailedImageDataUri;

  List<Message> get messages => _messages;
  Bot? get selectedBot => _selectedBot;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get canRetry =>
      !_isLoading &&
      _error != null &&
      (_lastFailedContent != null || _lastFailedImageDataUri != null);
  String get currentSessionId => _currentSessionId;
  Map<String, List<Message>> get sessionMessages => _sessionMessages;
  Map<String, List<Message>> get sessions => _sessionMessages;
  List<String> get sessionIds => List.unmodifiable(_sessionOrder);
  String? get preparedMessage => _preparedMessage;

  void clearError() {
    if (_error != null) {
      _error = null;
      notifyListeners();
    }
  }

  void setPreparedMessage(String? msg) {
    _preparedMessage = msg;
    notifyListeners();
  }

  void clearPreparedMessage() {
    if (_preparedMessage != null) {
      _preparedMessage = null;
      notifyListeners();
    }
  }

  /// Calculate total cost spent in the active chat session
  double get currentSessionTotalCost {
    return _messages.fold(0.0, (sum, msg) => sum + (msg.cost ?? 0.0));
  }

  /// Calculate total tokens used in the active chat session
  int get currentSessionTotalTokens {
    return _messages.fold(0, (sum, msg) => sum + msg.totalTokens);
  }

  /// Formatted current session cost (e.g. "$0.0125")
  String get formattedSessionCost {
    final cost = currentSessionTotalCost;
    if (cost <= 0) return '';
    if (cost < 0.0001) return '<\$0.0001';
    return '\$${cost.toStringAsFixed(4)}';
  }

  /// Export current conversation session into Markdown text format
  String exportChatToMarkdown() {
    if (_messages.isEmpty) return '';

    final sb = StringBuffer();
    sb.writeln('# FlutterAI Chat History');
    if (_selectedBot != null) {
      sb.writeln('**Bot:** ${_selectedBot!.name} (`${_selectedBot!.model}`)');
    }
    if (formattedSessionCost.isNotEmpty || currentSessionTotalTokens > 0) {
      final costPart =
          formattedSessionCost.isNotEmpty ? '$formattedSessionCost ' : '';
      sb.writeln(
          '**Usage:** $costPart($currentSessionTotalTokens tokens)');
    }
    sb.writeln(
        '**Date:** ${DateTime.now().toLocal().toString().split('.').first}');
    sb.writeln('\n---\n');

    for (final msg in _messages) {
      final roleName = msg.role == MessageRole.user ? 'User' : 'Assistant';
      sb.writeln('### $roleName');
      if (msg.thinkingContent != null && msg.thinkingContent!.isNotEmpty) {
        sb.writeln('<details><summary>Reasoning</summary>\n');
        sb.writeln(msg.thinkingContent);
        sb.writeln('\n</details>\n');
      }
      sb.writeln(msg.content);
      if (msg.formattedCost.isNotEmpty) {
        sb.writeln('\n*(${msg.totalTokens} tokens • ${msg.formattedCost})*');
      }
      sb.writeln('\n---\n');
    }

    return sb.toString();
  }

  static const String _sessionsKey = 'chat_sessions_list';
  static const String _sessionPrefix = 'chat_session_';

  ChatProvider(this._openRouterService, this._settingsProvider) {
    _initSession();
  }

  void selectBot(Bot bot) {
    _selectedBot = bot;
    notifyListeners();
  }

  /// Keep [selectedBot] synchronized when bots are refreshed, edited, or deleted.
  void syncSelectedBot(List<Bot> bots) {
    if (bots.isEmpty) {
      if (_selectedBot != null) {
        _selectedBot = null;
        notifyListeners();
      }
      return;
    }
    if (_selectedBot == null) {
      _selectedBot = bots.first;
      notifyListeners();
      return;
    }
    final match = bots.where((b) => b.id == _selectedBot!.id).firstOrNull;
    if (match != null) {
      if (match.name != _selectedBot!.name ||
          match.model != _selectedBot!.model ||
          match.promptPrice != _selectedBot!.promptPrice ||
          match.completionPrice != _selectedBot!.completionPrice ||
          match.systemPrompt != _selectedBot!.systemPrompt ||
          match.temperature != _selectedBot!.temperature ||
          match.maxTokens != _selectedBot!.maxTokens ||
          match.iconName != _selectedBot!.iconName) {
        _selectedBot = match;
        notifyListeners();
      }
    } else {
      _selectedBot = bots.first;
      notifyListeners();
    }
  }

  void _initSession() {
    _currentSessionId = const Uuid().v4();
    _messages = [];
    _loadSessions();
  }

  Future<void> _loadSessions() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final sessionIds = prefs.getStringList(_sessionsKey) ?? [];

      _sessionOrder.clear();
      _sessionMessages.clear();

      for (final id in sessionIds) {
        final messagesJson = prefs.getStringList('$_sessionPrefix$id');
        if (messagesJson != null) {
          _sessionMessages[id] = messagesJson.map((str) {
            return Message.fromJson(jsonDecode(str));
          }).toList();
          _sessionOrder.add(id);
        }
      }
      notifyListeners();
    } catch (e) {
      debugPrint('Error loading chat sessions: $e');
    }
  }

  Future<void> _saveCurrentSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // Keep most recently updated session at the top
      _sessionOrder.remove(_currentSessionId);
      _sessionOrder.insert(0, _currentSessionId);

      await prefs.setStringList(_sessionsKey, List.from(_sessionOrder));

      final messagesJson =
          _messages.map((msg) => jsonEncode(msg.toJson())).toList();
      await prefs.setStringList(
          '$_sessionPrefix$_currentSessionId', messagesJson);

      _sessionMessages[_currentSessionId] = List.from(_messages);
      notifyListeners();
    } catch (e) {
      debugPrint('Error saving chat session: $e');
    }
  }

  String _cleanErrorMessage(Object e) {
    final text = e.toString();
    if (text.startsWith('Exception: ')) {
      return text.substring('Exception: '.length);
    }
    return text;
  }

  Future<void> sendMessage(String content, {File? imageFile}) async {
    final trimmed = content.trim();
    if (trimmed.isEmpty && imageFile == null) return;
    if (_isLoading) return;
    if (_selectedBot == null) {
      _error = Languages.msgPleaseSelectBot;
      notifyListeners();
      return;
    }

    _error = null;
    _lastFailedContent = null;
    _lastFailedImageDataUri = null;
    _isLoading = true;

    // Convert image before creating the message so preview & history stay consistent.
    final imageDataUri = await _fileToBase64DataUri(imageFile);

    final userMessage = Message(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      sessionId: _currentSessionId,
      role: MessageRole.user,
      content: trimmed,
      timestamp: DateTime.now(),
      imageUrl: imageFile?.path,
      imageBase64: imageDataUri,
    );

    _messages.add(userMessage);
    notifyListeners();

    await _dispatchToAssistant(
      prompt: trimmed,
      imageDataUri: imageDataUri,
    );
  }

  /// Retry the last failed user message without duplicating it in history.
  Future<void> retryLastMessage() async {
    if (!canRetry || _selectedBot == null) return;
    final prompt = _lastFailedContent ?? '';
    final imageDataUri = _lastFailedImageDataUri;

    _error = null;
    _isLoading = true;
    notifyListeners();

    await _dispatchToAssistant(
      prompt: prompt,
      imageDataUri: imageDataUri,
    );
  }

  Future<void> _dispatchToAssistant({
    required String prompt,
    String? imageDataUri,
  }) async {
    try {
      final history = _messages.length > 1
          ? _messages.sublist(0, _messages.length - 1)
          : const <Message>[];

      final assistantMessage = await _openRouterService.sendMessage(
        prompt: prompt,
        bot: _selectedBot!,
        history: history,
        imageUrl: imageDataUri,
        systemPrompt: _settingsProvider.systemPrompt,
        sessionId: _currentSessionId,
        temperature: _settingsProvider.temperature,
        maxTokens: _settingsProvider.maxTokens,
        reasoningEffort: _settingsProvider.reasoningEffort,
      );

      _lastFailedContent = null;
      _lastFailedImageDataUri = null;
      _messages.add(assistantMessage);
      await _saveCurrentSession();
    } catch (e) {
      _error = _cleanErrorMessage(e);
      _lastFailedContent = prompt;
      _lastFailedImageDataUri = imageDataUri;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void startNewSession() {
    _currentSessionId = const Uuid().v4();
    _messages = [];
    _error = null;
    _lastFailedContent = null;
    _lastFailedImageDataUri = null;
    notifyListeners();
  }

  /// Alias for [startNewSession] used by the welcome/session screens.
  void createNewSession() => startNewSession();

  void loadSession(String sessionId) {
    if (_sessionMessages.containsKey(sessionId)) {
      _currentSessionId = sessionId;
      _messages = List.from(_sessionMessages[sessionId]!);
      _error = null;
      _lastFailedContent = null;
      _lastFailedImageDataUri = null;
      notifyListeners();
    }
  }

  /// Alias for [loadSession] used by the welcome/session screens.
  void switchSession(String sessionId) => loadSession(sessionId);

  Future<void> deleteSession(String sessionId) async {
    await deleteSessions([sessionId]);
  }

  /// Atomically delete one or more sessions without SharedPreferences race conditions.
  Future<void> deleteSessions(Iterable<String> idsToDelete) async {
    final targetIds = idsToDelete.toSet();
    if (targetIds.isEmpty) return;

    try {
      final prefs = await SharedPreferences.getInstance();
      _sessionOrder.removeWhere(targetIds.contains);
      await prefs.setStringList(_sessionsKey, List.from(_sessionOrder));

      for (final id in targetIds) {
        await prefs.remove('$_sessionPrefix$id');
        _sessionMessages.remove(id);
      }

      if (targetIds.contains(_currentSessionId)) {
        startNewSession();
      } else {
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Error deleting chat session(s): $e');
    }
  }
}
