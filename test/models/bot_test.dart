import 'package:flutter_test/flutter_test.dart';
import 'package:openrouterapp/models/bot.dart';

void main() {
  group('Bot', () {
    test('fromJson parses pricing fields and toJson serializes them', () {
      final bot = Bot.fromJson({
        'id': '1',
        'name': 'Test Bot',
        'model': 'openai/gpt-4o-mini',
        'iconName': 'chat',
        'promptPrice': 0.00000015,
        'completionPrice': 0.00000060,
      });

      expect(bot.promptPrice, 0.00000015);
      expect(bot.completionPrice, 0.00000060);

      final json = bot.toJson();
      expect(json['id'], '1');
      expect(json['name'], 'Test Bot');
      expect(json['model'], 'openai/gpt-4o-mini');
      expect(json['iconName'], 'chat');
      expect(json['promptPrice'], 0.00000015);
      expect(json['completionPrice'], 0.00000060);
    });

    test('copyWith updates and clears nullable pricing fields', () {
      const bot = Bot(
        id: '1',
        name: 'Test Bot',
        model: 'openai/gpt-4o-mini',
        iconName: 'chat',
        promptPrice: 0.00000015,
        completionPrice: 0.00000060,
      );

      final updated = bot.copyWith(promptPrice: 0.00000020);
      expect(updated.promptPrice, 0.00000020);
      expect(updated.completionPrice, 0.00000060);

      final cleared = updated.copyWith(completionPrice: null);
      expect(cleared.completionPrice, isNull);
    });

    test('formattedPricing returns formatted USD per 1M tokens', () {
      const bot = Bot(
        id: '1',
        name: 'Test Bot',
        model: 'openai/gpt-4o-mini',
        iconName: 'chat',
        promptPrice: 0.00000015,
        completionPrice: 0.00000060,
      );

      expect(
        bot.formattedPricing,
        '\$0.15 / \$0.60 per 1M tkn',
      );
    });

    test('formattedPricing returns Free for zero-cost models', () {
      const bot = Bot(
        id: '2',
        name: 'Free Bot',
        model: 'meta-llama/llama-3:free',
        promptPrice: 0.0,
        completionPrice: 0.0,
      );

      expect(bot.isFree, isTrue);
      expect(bot.formattedPricing, 'Free');
    });

    test('formattedPricing is empty when no prices are available', () {
      const bot = Bot(
        id: '1',
        name: 'Test Bot',
        model: 'openai/gpt-4o-mini',
      );

      expect(bot.isFree, isFalse);
      expect(bot.formattedPricing, isEmpty);
    });
  });
}
