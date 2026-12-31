import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:markdown/markdown.dart' as md;
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:openrouterapp/main.dart';
import 'package:openrouterapp/core/markdown/markdown_normalizer.dart';
import 'package:openrouterapp/languages/languages.dart';
import 'package:openrouterapp/models/bot.dart';
import 'package:openrouterapp/providers/bot_provider.dart';
import 'package:openrouterapp/providers/chat_provider.dart';
import 'package:openrouterapp/providers/settings_provider.dart';
import 'package:openrouterapp/services/openrouter_service.dart';
import 'package:openrouterapp/widgets/bot_editor_dialog.dart';
import 'package:openrouterapp/widgets/markdown_latex_extension.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('MyApp shows WelcomeScreen when no API key is set',
      (WidgetTester tester) async {
    final openRouterService = OpenRouterService();
    final settingsProvider = SettingsProvider();
    await settingsProvider.loadSettings();
    final botProvider = BotProvider(autoLoad: false);
    await botProvider.initializeBots();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<SettingsProvider>.value(
              value: settingsProvider),
          ChangeNotifierProvider<BotProvider>.value(value: botProvider),
          Provider<OpenRouterService>.value(value: openRouterService),
          ChangeNotifierProvider<ChatProvider>(
            create: (_) => ChatProvider(openRouterService, settingsProvider),
          ),
        ],
        child: const MyApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(Languages.appTitleMain), findsOneWidget);
    expect(find.text(Languages.buttonContinue), findsOneWidget);
  });

  testWidgets('BotEditorDialog handles duplicate models and high maxTokens',
      (WidgetTester tester) async {
    const bot = Bot(
      id: 'b1',
      name: 'Custom Bot',
      model: 'openai/gpt-4o-mini',
      temperature: 1.2,
      maxTokens: 16384,
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: BotEditorDialog(
            bot: bot,
            availableModels: [
              'openai/gpt-4o-mini',
              'openai/gpt-4o-mini',
              'anthropic/claude-sonnet-4.5',
            ],
          ),
        ),
      ),
    );

    expect(find.text(Languages.titleEditBot), findsOneWidget);
    expect(find.text('16384'), findsOneWidget);
  });

  test(r'DoubleDollarLatexBlockSyntax parses multi-line $$ blocks', () {
    final doc = md.Document(
      extensionSet: md.ExtensionSet.gitHubFlavored,
      blockSyntaxes: const [
        LatexBlockSyntax(),
        DoubleDollarLatexBlockSyntax(),
        BracketLatexBlockSyntax(),
      ],
    );

    final nodes = doc.parseLines([r'$$', 'E = mc^2', r'$$']);
    expect(nodes, hasLength(1));
    final el = nodes.first as md.Element;
    expect(el.tag, 'latex');
    expect(el.textContent, 'E = mc^2');
  });

  test('MarkdownNormalizer inserts table separator only once and keeps italics',
      () {
    final normalizer = MarkdownNormalizer();
    const input = '*italic* text\n\n| A | B |\n| 1 | 2 |\n| 3 | 4 |';
    final output = normalizer.normalize(input);

    expect(output, contains('*italic*'));
    expect(
      RegExp(r'\| --- \| --- \|').allMatches(output).length,
      1,
    );
  });

  test('OpenRouterService.init clears credentials when passed empty string',
      () {
    final service = OpenRouterService();
    service.init('  sk-test-123  ');
    expect(service.isInitialized, isTrue);

    service.init('   ');
    expect(service.isInitialized, isFalse);
  });

  test('BotProvider keeps user bots curated while storing API catalog separately',
      () async {
    final botProvider = BotProvider(autoLoad: false);
    await botProvider.initializeBots();
    final initialCount = botProvider.bots.length;

    await botProvider.syncWithApiBots(const [
      Bot(
        id: 'openai/gpt-4o-mini',
        name: 'OpenAI: GPT-4o Mini',
        model: 'openai/gpt-4o-mini',
        promptPrice: 0.00000015,
        completionPrice: 0.00000060,
      ),
      Bot(
        id: 'meta-llama/llama-3.3-70b-instruct:free',
        name: 'Meta: Llama 3.3 70B',
        model: 'meta-llama/llama-3.3-70b-instruct:free',
        promptPrice: 0.0,
        completionPrice: 0.0,
      ),
    ]);

    // User's bot list should NOT grow with all API models
    expect(botProvider.bots.length, initialCount);
    // Catalog holds the fetched OpenRouter models for BotEditorDialog search
    expect(botProvider.catalogModels.length, 2);
    // Existing bot pricing should be refreshed
    final gptMini = botProvider.getBotByModel('openai/gpt-4o-mini');
    expect(gptMini?.promptPrice, 0.00000015);
  });

  testWidgets('BotEditorDialog searchable model picker selects from catalog',
      (WidgetTester tester) async {
    Bot? saved;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BotEditorDialog(
            catalogModels: const [
              Bot(
                id: 'openai/gpt-4o-mini',
                name: 'GPT-4o Mini',
                model: 'openai/gpt-4o-mini',
                promptPrice: 0.00000015,
                completionPrice: 0.00000060,
              ),
              Bot(
                id: 'anthropic/claude-sonnet-4.5',
                name: 'Claude Sonnet 4.5',
                model: 'anthropic/claude-sonnet-4.5',
                promptPrice: 0.000003,
                completionPrice: 0.000015,
              ),
            ],
            onSave: (b) => saved = b,
          ),
        ),
      ),
    );

    // Open searchable model picker
    await tester.tap(find.text('openai/gpt-4o-mini'));
    await tester.pumpAndSettle();

    expect(find.text(Languages.titleSelectModel), findsOneWidget);

    // Pick Claude Sonnet 4.5
    await tester.tap(find.text('Claude Sonnet 4.5'));
    await tester.pumpAndSettle();

    expect(find.text('anthropic/claude-sonnet-4.5'), findsOneWidget);

    // Save the new bot
    await tester.tap(find.text(Languages.buttonCreate));
    await tester.pumpAndSettle();

    expect(saved, isNotNull);
    expect(saved!.model, 'anthropic/claude-sonnet-4.5');
    expect(saved!.promptPrice, 0.000003);
  });
}
