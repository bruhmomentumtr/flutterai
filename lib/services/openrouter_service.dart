// Default location: lib/services/openrouter_service.dart
// Service to handle OpenRouter API interactions

import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../models/message.dart';
import '../models/bot.dart';
import '../services/network_service.dart';
import '../languages/languages.dart';

class OpenRouterService {
  late Dio _dio;
  String? _apiKey;
  bool _isInitialized = false;

  bool get isInitialized => _isInitialized;

  OpenRouterService() {
    _dio = Dio(
      BaseOptions(
        baseUrl: 'https://openrouter.ai/api/v1',
        headers: {
          'Content-Type': 'application/json',
          'HTTP-Referer': 'https://github.com/bruhmomentumtr/flutterai',
          'X-Title': 'FlutterAI',
        },
        connectTimeout: const Duration(seconds: 20),
        receiveTimeout: const Duration(seconds: 120),
      ),
    );
  }

  // Initialize or clear service with API key
  void init(String apiKey) {
    final trimmed = apiKey.trim();
    if (trimmed.isEmpty) {
      _apiKey = null;
      _dio.options.headers.remove('Authorization');
      _isInitialized = false;
      return;
    }
    _apiKey = trimmed;
    _dio.options.headers['Authorization'] = 'Bearer $trimmed';
    _isInitialized = true;
  }

  // Alias for init
  void initialize(String apiKey) => init(apiKey);

  // Get available bots/models with pricing from OpenRouter
  Future<List<Bot>> getAvailableBotsWithPricing() async {
    if (!_isInitialized || _apiKey == null || _apiKey!.isEmpty) {
      return [];
    }

    try {
      final isConnected = await NetworkService.isConnected();
      if (!isConnected) {
        return [];
      }

      final response = await _dio.get('/models');
      if (response.statusCode == 200 && response.data != null) {
        final List<dynamic> data = response.data['data'] ?? [];
        return data.whereType<Map<String, dynamic>>().map((item) {
          final id = (item['id'] ?? '').toString();
          final name = (item['name'] as String?)?.trim().isNotEmpty == true
              ? item['name'] as String
              : id;
          final description = item['description'] as String?;
          final pricing = item['pricing'] as Map<String, dynamic>?;

          final double? promptPrice =
              double.tryParse(pricing?['prompt']?.toString() ?? '');
          final double? completionPrice =
              double.tryParse(pricing?['completion']?.toString() ?? '');

          return Bot(
            id: id,
            name: name,
            model: id,
            description: description,
            promptPrice: promptPrice,
            completionPrice: completionPrice,
          );
        }).where((b) => b.id.isNotEmpty).toList();
      }
    } catch (e) {
      debugPrint('Error fetching models with pricing: $e');
    }
    return [];
  }

  // Legacy string model list
  Future<List<String>> getAvailableModels() async {
    final bots = await getAvailableBotsWithPricing();
    if (bots.isNotEmpty) {
      return bots.map((b) => b.model).toList();
    }
    return [
      'openai/gpt-4o-mini',
      'openai/gpt-4o',
      'anthropic/claude-3.5-sonnet'
    ];
  }

  /// Build the content payload for a user message (text, image, or both).
  dynamic _buildMessageContent(String text, {String? imageDataUri}) {
    if (imageDataUri != null && imageDataUri.isNotEmpty) {
      final parts = <Map<String, dynamic>>[];
      if (text.trim().isNotEmpty) {
        parts.add({'type': 'text', 'text': text});
      }
      parts.add({
        'type': 'image_url',
        'image_url': {'url': imageDataUri},
      });
      return parts;
    }
    return text;
  }

  /// Extract reasoning/thinking content either from OpenRouter's `reasoning`
  /// field or from inline `<think>...</think>` / `<thinking>...</thinking>` tags.
  ({String content, String? thinking}) _extractThinking(
      String rawContent, dynamic rawReasoning) {
    String? thinking;
    if (rawReasoning is String && rawReasoning.trim().isNotEmpty) {
      thinking = rawReasoning.trim();
    }

    var content = rawContent;
    final tagPattern = RegExp(
      r'<(?:think|thinking|antThinking)>([\s\S]*?)</(?:think|thinking|antThinking)>',
      caseSensitive: false,
    );
    final matches = tagPattern.allMatches(content).toList();
    if (matches.isNotEmpty) {
      final extracted = matches
          .map((m) => (m.group(1) ?? '').trim())
          .where((s) => s.isNotEmpty)
          .join('\n\n');
      if (extracted.isNotEmpty) {
        thinking = thinking == null ? extracted : '$thinking\n\n$extracted';
      }
      content = content.replaceAll(tagPattern, '').trim();
    }

    return (content: content, thinking: thinking);
  }

  String _extractDioErrorMessage(DioException e) {
    final statusCode = e.response?.statusCode;
    if (statusCode == 401) {
      return Languages.errorApiKeyNotInitialized;
    }

    final data = e.response?.data;
    if (data is Map<String, dynamic>) {
      final err = data['error'];
      if (err is Map<String, dynamic>) {
        final msg = err['message']?.toString();
        if (msg != null && msg.isNotEmpty) {
          return statusCode != null ? 'HTTP $statusCode: $msg' : msg;
        }
      } else if (err is String && err.isNotEmpty) {
        return statusCode != null ? 'HTTP $statusCode: $err' : err;
      }
    }

    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.sendTimeout) {
      return '${Languages.errorNetworkConnection} (Timeout)';
    }

    return '${Languages.errorNetworkConnection}: ${e.message ?? statusCode ?? 'Unknown error'}';
  }

  // Send message to OpenRouter API and return response Message
  Future<Message> sendMessage({
    required String prompt,
    required Bot bot,
    List<Message> history = const [],
    String? imageUrl,
    String? systemPrompt,
    String? sessionId,
    double? temperature,
    int? maxTokens,
    String? reasoningEffort,
  }) async {
    if (!_isInitialized || _apiKey == null) {
      throw Exception(Languages.errorApiKeyNotInitialized);
    }

    final isConnected = await NetworkService.isConnected();
    if (!isConnected) {
      throw Exception(Languages.errorNetworkConnection);
    }

    final messages = <Map<String, dynamic>>[];

    // Bot-specific system prompt overrides the global default system prompt
    final effectiveSystemPrompt =
        (bot.systemPrompt != null && bot.systemPrompt!.trim().isNotEmpty)
            ? bot.systemPrompt!.trim()
            : (systemPrompt != null && systemPrompt.trim().isNotEmpty
                ? systemPrompt.trim()
                : null);

    if (effectiveSystemPrompt != null) {
      messages.add({
        'role': 'system',
        'content': effectiveSystemPrompt,
      });
    }

    for (final msg in history) {
      // Skip system messages already injected above
      if (msg.role == MessageRole.system) continue;
      final contentPayload = msg.role == MessageRole.user
          ? _buildMessageContent(msg.content, imageDataUri: msg.imageBase64)
          : msg.content;
      messages.add({
        'role': msg.role.name,
        'content': contentPayload,
      });
    }

    messages.add({
      'role': 'user',
      'content': _buildMessageContent(prompt, imageDataUri: imageUrl),
    });

    // Bot-specific temperature and maxTokens take precedence over global defaults
    final effectiveTemperature = bot.temperature ?? temperature;
    final effectiveMaxTokens = bot.maxTokens ?? maxTokens;

    final requestBody = <String, dynamic>{
      'model': bot.model,
      'messages': messages,
      if (effectiveTemperature != null) 'temperature': effectiveTemperature,
      if (effectiveMaxTokens != null) 'max_tokens': effectiveMaxTokens,
      if (reasoningEffort != null && reasoningEffort.isNotEmpty)
        'reasoning': {'effort': reasoningEffort},
    };

    try {
      final response = await _dio.post('/chat/completions', data: requestBody);

      if (response.statusCode == 200 && response.data != null) {
        final data = response.data;
        if (data is Map<String, dynamic> && data['error'] != null) {
          final err = data['error'];
          final msg = err is Map ? err['message']?.toString() : err.toString();
          throw Exception(msg ?? 'API returned an error');
        }

        final choices = data['choices'] as List?;
        if (choices == null || choices.isEmpty) {
          throw Exception('API returned empty choices');
        }

        final messageObj = choices[0]['message'] as Map<String, dynamic>? ?? {};
        final rawContent = messageObj['content'] as String? ?? '';
        final rawReasoning =
            messageObj['reasoning'] ?? messageObj['reasoning_content'];
        final extracted = _extractThinking(rawContent, rawReasoning);

        final usage = data['usage'] as Map<String, dynamic>?;

        int? promptTokens;
        int? completionTokens;
        double? cost;

        if (usage != null) {
          promptTokens = (usage['prompt_tokens'] as num?)?.toInt();
          completionTokens = (usage['completion_tokens'] as num?)?.toInt();
          final apiCost = (usage['cost'] as num?)?.toDouble();

          if (apiCost != null && apiCost >= 0) {
            cost = apiCost;
          } else if (promptTokens != null && completionTokens != null) {
            final pPrice = bot.promptPrice ?? 0.0;
            final cPrice = bot.completionPrice ?? 0.0;
            cost = (promptTokens * pPrice) + (completionTokens * cPrice);
          }
        }

        return Message(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          sessionId: sessionId,
          role: MessageRole.assistant,
          content: extracted.content,
          thinkingContent: extracted.thinking,
          timestamp: DateTime.now(),
          promptTokens: promptTokens,
          completionTokens: completionTokens,
          cost: cost,
        );
      } else {
        throw Exception('API Error: ${response.statusCode}');
      }
    } on DioException catch (e) {
      throw Exception(_extractDioErrorMessage(e));
    }
  }
}
