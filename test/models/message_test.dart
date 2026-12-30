import 'package:flutter_test/flutter_test.dart';
import 'package:openrouterapp/models/message.dart';

void main() {
  group('Message', () {
    test('fromJson parses ISO and epoch timestamps plus token and cost fields',
        () {
      final message = Message.fromJson({
        'id': '1',
        'role': 'assistant',
        'content': 'Hello',
        'timestamp': 1234567890,
        'sessionId': 'session-1',
        'prompt_tokens': 12,
        'completionTokens': 34,
        'cost': 0.0015,
        'thinkingContent': 'Step 1',
      });

      expect(message.promptTokens, 12);
      expect(message.completionTokens, 34);
      expect(message.cost, 0.0015);
      expect(message.thinkingContent, 'Step 1');
      expect(message.timestamp, DateTime.fromMillisecondsSinceEpoch(1234567890));
    });

    test('toJson serializes token and cost fields', () {
      final message = Message(
        id: '1',
        role: MessageRole.assistant,
        content: 'Hello',
        timestamp: DateTime.fromMillisecondsSinceEpoch(1234567890),
        sessionId: 'session-1',
        promptTokens: 12,
        completionTokens: 34,
        cost: 0.0015,
      );

      final json = message.toJson();
      expect(json['promptTokens'], 12);
      expect(json['completionTokens'], 34);
      expect(json['cost'], 0.0015);
      expect(json['role'], 'assistant');
    });

    test('copyWith updates and clears nullable token and cost fields', () {
      final message = Message(
        id: '1',
        role: MessageRole.assistant,
        content: 'Hello',
        timestamp: DateTime.now(),
        sessionId: 'session-1',
        promptTokens: 12,
        completionTokens: 34,
        cost: 0.0015,
      );

      final updated = message.copyWith(promptTokens: 20, cost: 0.0025);
      expect(updated.promptTokens, 20);
      expect(updated.completionTokens, 34);
      expect(updated.cost, 0.0025);

      final cleared = updated.copyWith(completionTokens: null, cost: null);
      expect(cleared.completionTokens, isNull);
      expect(cleared.cost, isNull);
    });

    test('totalTokens and formattedCost return expected values', () {
      final message = Message(
        id: '1',
        role: MessageRole.assistant,
        content: 'Hello',
        timestamp: DateTime.now(),
        sessionId: 'session-1',
        promptTokens: 12,
        completionTokens: 34,
        cost: 0.0015,
      );

      expect(message.totalTokens, 46);
      expect(message.formattedCost, '\$0.0015');
      expect(message.hasTokenUsage, isTrue);
    });

    test('totalTokens is 0 and formattedCost is empty when no data is present',
        () {
      final message = Message(
        id: '1',
        role: MessageRole.assistant,
        content: 'Hello',
        timestamp: DateTime.now(),
        sessionId: 'session-1',
      );

      expect(message.totalTokens, 0);
      expect(message.hasTokenUsage, isFalse);
      expect(message.formattedCost, isEmpty);
    });
  });
}
