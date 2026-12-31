// Default location: lib/screens/chat_screen.dart
// Main chat screen for the application

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../providers/chat_provider.dart';
import '../providers/bot_provider.dart';
import '../providers/settings_provider.dart';
import '../models/bot.dart';
import '../services/openrouter_service.dart';
import '../languages/languages.dart';
import '../widgets/message_bubble.dart';
import '../widgets/message_input.dart';
import '../widgets/bot_selection.dart';
import '../widgets/bot_editor_dialog.dart';
import '../screens/session_list_screen.dart';
import '../screens/settings_screen.dart';
import '../core/theme/app_spacing.dart';
import '../core/animations/animated_widgets.dart';
import '../core/animations/page_transitions.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final ScrollController _scrollController = ScrollController();
  bool _isRefreshingModels = false;
  bool _showScrollToBottom = false;
  int _lastRenderedItemCount = 0;
  bool _wasLoading = false;

  static const List<({IconData icon, String title, String prompt})>
      _quickPrompts = [
    (
      icon: Icons.lightbulb_outline_rounded,
      title: 'Explain a concept',
      prompt: 'Explain quantum entanglement in simple terms with an analogy.',
    ),
    (
      icon: Icons.code_rounded,
      title: 'Write clean code',
      prompt: 'Write a clean Dart function to debounce search input.',
    ),
    (
      icon: Icons.functions_rounded,
      title: 'Solve with LaTeX',
      prompt: 'Derive the quadratic formula step by step using LaTeX.',
    ),
    (
      icon: Icons.summarize_outlined,
      title: 'Brainstorm ideas',
      prompt: 'Give me 5 creative weekend app project ideas with pros & cons.',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _fetchModelsAndPricing(showFeedback: false);
    });
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    final isFarFromBottom = (position.maxScrollExtent - position.pixels) > 160;
    if (isFarFromBottom != _showScrollToBottom) {
      setState(() => _showScrollToBottom = isFarFromBottom);
    }
  }

  Future<void> _fetchModelsAndPricing({bool showFeedback = true}) async {
    if (_isRefreshingModels) return;
    final openRouterService =
        Provider.of<OpenRouterService>(context, listen: false);
    final botProvider = Provider.of<BotProvider>(context, listen: false);
    final chatProvider = Provider.of<ChatProvider>(context, listen: false);

    setState(() => _isRefreshingModels = true);
    int fetchedCount = 0;

    try {
      if (openRouterService.isInitialized) {
        final botsWithPricing =
            await openRouterService.getAvailableBotsWithPricing();
        fetchedCount = botsWithPricing.length;
        if (botsWithPricing.isNotEmpty) {
          await botProvider.syncWithApiBots(botsWithPricing);
        }
      }
      chatProvider.syncSelectedBot(botProvider.bots);
    } finally {
      if (mounted) {
        setState(() => _isRefreshingModels = false);
        if (showFeedback) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                fetchedCount > 0
                    ? Languages.msgModelsRefreshed
                    : Languages.msgNoModelsFetched,
              ),
              duration: const Duration(seconds: 2),
            ),
          );
        }
      }
    }
  }

  void _showBotEditorDialog(BuildContext context, {Bot? bot}) {
    final botProvider = Provider.of<BotProvider>(context, listen: false);
    final chatProvider = Provider.of<ChatProvider>(context, listen: false);

    showDialog<Bot>(
      context: context,
      builder: (dialogContext) => BotEditorDialog(
        bot: bot,
        availableModels: botProvider.bots.map((b) => b.model).toList(),
        catalogModels: botProvider.catalogModels,
        onSave: (savedBot) async {
          if (bot == null) {
            await botProvider.addBot(savedBot);
          } else {
            await botProvider.updateBot(savedBot);
          }
          chatProvider.selectBot(savedBot);
        },
        onDelete: bot == null || botProvider.bots.length <= 1
            ? null
            : (botToDelete) async {
                await botProvider.deleteBot(botToDelete.id);
                chatProvider.syncSelectedBot(botProvider.bots);
              },
      ),
    );
  }

  Future<void> _exportChatMarkdown(ChatProvider chatProvider) async {
    final markdown = chatProvider.exportChatToMarkdown();
    if (markdown.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: markdown));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(Languages.msgExportedToClipboard),
        duration: Duration(seconds: 2),
      ),
    );
  }

  void _scrollToBottom({bool animated = true}) {
    if (!_scrollController.hasClients) return;
    final target = _scrollController.position.maxScrollExtent;
    if (animated) {
      _scrollController.animateTo(
        target,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    } else {
      _scrollController.jumpTo(target);
    }
  }

  void _openSettings() {
    Navigator.of(context)
        .push(FadeSlideTransition(page: const SettingsScreen()))
        .then((_) {
      if (mounted) {
        final settings = context.read<SettingsProvider>();
        if (settings.hasApiKey) {
          _fetchModelsAndPricing(showFeedback: false);
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final chatProvider = Provider.of<ChatProvider>(context);
    final botProvider = Provider.of<BotProvider>(context);
    final settingsProvider = Provider.of<SettingsProvider>(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    // Ensure a default bot is selected if available
    if (chatProvider.selectedBot == null && botProvider.bots.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          chatProvider.syncSelectedBot(botProvider.bots);
        }
      });
    }

    // Only auto-scroll when a new message arrives or loading starts
    final currentCount = chatProvider.messages.length;
    final shouldScroll = currentCount > _lastRenderedItemCount ||
        (chatProvider.isLoading && !_wasLoading);
    _lastRenderedItemCount = currentCount;
    _wasLoading = chatProvider.isLoading;

    if (shouldScroll) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());
    }

    final totalListItems =
        chatProvider.messages.length + (chatProvider.isLoading ? 1 : 0);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: AppSpacing.md,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              chatProvider.selectedBot?.name ?? Languages.appTitleMain,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            if (chatProvider.formattedSessionCost.isNotEmpty ||
                chatProvider.currentSessionTotalTokens > 0)
              Text(
                chatProvider.formattedSessionCost.isNotEmpty
                    ? '${Languages.labelUsage}: ${chatProvider.formattedSessionCost} · ${chatProvider.currentSessionTotalTokens} tkn'
                    : '${chatProvider.currentSessionTotalTokens} tkn',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  color: scheme.onSurfaceVariant,
                ),
              ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_comment_outlined),
            tooltip: Languages.tooltipNewChat,
            onPressed: chatProvider.messages.isEmpty
                ? null
                : () => chatProvider.startNewSession(),
          ),
          IconButton(
            icon: const Icon(Icons.history_rounded),
            tooltip: Languages.titleSessionList,
            onPressed: () {
              Navigator.of(context).push(
                FadeSlideTransition(page: const SessionListScreen()),
              );
            },
          ),
          PopupMenuButton<String>(
            icon: _isRefreshingModels
                ? SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: scheme.primary,
                    ),
                  )
                : const Icon(Icons.more_vert_rounded),
            onSelected: (value) {
              switch (value) {
                case 'settings':
                  _openSettings();
                  break;
                case 'refresh':
                  _fetchModelsAndPricing(showFeedback: true);
                  break;
                case 'export':
                  _exportChatMarkdown(chatProvider);
                  break;
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'settings',
                child: ListTile(
                  leading: Icon(Icons.settings_outlined),
                  title: Text(Languages.textSettings),
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                ),
              ),
              const PopupMenuItem(
                value: 'refresh',
                child: ListTile(
                  leading: Icon(Icons.refresh_rounded),
                  title: Text(Languages.tooltipRefreshModels),
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                ),
              ),
              if (chatProvider.messages.isNotEmpty)
                const PopupMenuItem(
                  value: 'export',
                  child: ListTile(
                    leading: Icon(Icons.ios_share_rounded),
                    title: Text(Languages.tooltipExportMarkdown),
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                  ),
                ),
            ],
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.xs,
                AppSpacing.md,
                AppSpacing.xs,
              ),
              child: BotSelection(
                bots: botProvider.bots,
                selectedBot: chatProvider.selectedBot,
                onSelectBot: (bot) => chatProvider.selectBot(bot),
                onAddBot: () => _showBotEditorDialog(context),
                onEditBot: (bot) => _showBotEditorDialog(context, bot: bot),
                onDeleteBot: (bot) async {
                  await botProvider.deleteBot(bot.id);
                  chatProvider.syncSelectedBot(botProvider.bots);
                },
                onResetBots: () async {
                  await botProvider.resetToDefaultBots();
                  chatProvider.syncSelectedBot(botProvider.bots);
                },
              ),
            ),
            if (chatProvider.error != null)
              _buildErrorBanner(context, chatProvider, settingsProvider),
            Expanded(
              child: Stack(
                children: [
                  chatProvider.messages.isEmpty && !chatProvider.isLoading
                      ? _buildEmptyState(context, chatProvider)
                      : ListView.builder(
                          controller: _scrollController,
                          padding: const EdgeInsets.only(
                            top: AppSpacing.xs,
                            bottom: AppSpacing.md,
                          ),
                          itemCount: totalListItems,
                          itemBuilder: (context, index) {
                            if (index >= chatProvider.messages.length) {
                              return _buildTypingRow(context);
                            }
                            final message = chatProvider.messages[index];
                            return MessageBubble(
                              key: ValueKey(message.id),
                              message: message,
                            );
                          },
                        ),
                  if (_showScrollToBottom && chatProvider.messages.isNotEmpty)
                    Positioned(
                      right: AppSpacing.md,
                      bottom: AppSpacing.sm,
                      child: FloatingActionButton.small(
                        heroTag: 'scrollToBottom',
                        onPressed: () => _scrollToBottom(),
                        backgroundColor: scheme.surfaceContainerHigh,
                        foregroundColor: scheme.onSurface,
                        elevation: 2,
                        child: const Icon(Icons.keyboard_arrow_down_rounded),
                      ),
                    ),
                ],
              ),
            ),
            MessageInput(
              onSendMessage: (content, imageFile) {
                chatProvider.sendMessage(content, imageFile: imageFile);
              },
              isLoading: chatProvider.isLoading,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorBanner(
    BuildContext context,
    ChatProvider chatProvider,
    SettingsProvider settingsProvider,
  ) {
    final scheme = Theme.of(context).colorScheme;
    final needsKey = !settingsProvider.hasApiKey;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        0,
        AppSpacing.md,
        AppSpacing.xs,
      ),
      child: Material(
        color: scheme.errorContainer,
        borderRadius: AppSpacing.borderRadiusMd,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: 10,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Icon(
                Icons.error_outline_rounded,
                color: scheme.onErrorContainer,
                size: 20,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  chatProvider.error!,
                  style: TextStyle(
                    color: scheme.onErrorContainer,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              if (needsKey)
                TextButton(
                  onPressed: _openSettings,
                  style: TextButton.styleFrom(
                    foregroundColor: scheme.onErrorContainer,
                    visualDensity: VisualDensity.compact,
                  ),
                  child: const Text(Languages.labelOpenSettings),
                )
              else if (chatProvider.canRetry)
                TextButton(
                  onPressed: () => chatProvider.retryLastMessage(),
                  style: TextButton.styleFrom(
                    foregroundColor: scheme.onErrorContainer,
                    visualDensity: VisualDensity.compact,
                  ),
                  child: const Text(Languages.textRetry),
                ),
              IconButton(
                icon: Icon(
                  Icons.close_rounded,
                  size: 18,
                  color: scheme.onErrorContainer,
                ),
                tooltip: Languages.labelDismiss,
                visualDensity: VisualDensity.compact,
                onPressed: chatProvider.clearError,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTypingRow(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 8,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 30,
            height: 30,
            margin: const EdgeInsets.only(right: AppSpacing.xs),
            decoration: BoxDecoration(
              color: scheme.primaryContainer,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.auto_awesome_rounded,
              size: 16,
              color: scheme.onPrimaryContainer,
            ),
          ),
          const TypingIndicator(),
          const SizedBox(width: AppSpacing.xs),
          Text(
            Languages.labelThinking,
            style: TextStyle(
              fontSize: 12,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, ChatProvider chatProvider) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final bot = chatProvider.selectedBot;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      scheme.primary,
                      scheme.tertiary,
                    ],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: scheme.primary.withValues(alpha: 0.28),
                      blurRadius: 20,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Icon(
                  botIconData(bot?.iconName ?? 'auto_awesome'),
                  size: 32,
                  color: scheme.onPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                bot?.name ?? Languages.appTitleMain,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.3,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                Languages.textSendMessageToStart,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.lg),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                alignment: WrapAlignment.center,
                children: _quickPrompts.map((item) {
                  return Material(
                    color: isDark ? scheme.surfaceContainer : scheme.surface,
                    borderRadius: AppSpacing.borderRadiusMd,
                    child: InkWell(
                      borderRadius: AppSpacing.borderRadiusMd,
                      onTap: () => chatProvider.setPreparedMessage(item.prompt),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: AppSpacing.borderRadiusMd,
                          border: Border.all(
                            color: scheme.outlineVariant.withValues(alpha: 0.7),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(item.icon, size: 16, color: scheme.primary),
                            const SizedBox(width: 6),
                            Text(
                              item.title,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: scheme.onSurface,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
