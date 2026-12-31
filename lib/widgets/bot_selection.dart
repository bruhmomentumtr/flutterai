// Default location: lib/widgets/bot_selection.dart
// Searchable bot and model selection widget with pricing display

import 'package:flutter/material.dart';
import '../models/bot.dart';
import '../languages/languages.dart';
import '../core/theme/app_spacing.dart';

/// Maps a bot's [iconName] string to a Material [IconData].
IconData botIconData(String? iconName) {
  switch (iconName) {
    case 'chat':
      return Icons.chat_bubble_outline_rounded;
    case 'edit':
      return Icons.edit_note_rounded;
    case 'code':
      return Icons.code_rounded;
    case 'science':
      return Icons.science_outlined;
    case 'school':
      return Icons.school_outlined;
    case 'auto_awesome':
      return Icons.auto_awesome_rounded;
    case 'psychology':
      return Icons.psychology_outlined;
    case 'smart_toy':
    default:
      return Icons.smart_toy_outlined;
  }
}

class BotSelection extends StatefulWidget {
  final List<Bot> bots;
  final Bot? selectedBot;
  final Function(Bot) onSelectBot;
  final VoidCallback onAddBot;
  final Function(Bot) onEditBot;
  final Future<void> Function(Bot)? onDeleteBot;
  final Future<void> Function()? onResetBots;

  const BotSelection({
    super.key,
    required this.bots,
    this.selectedBot,
    required this.onSelectBot,
    required this.onAddBot,
    required this.onEditBot,
    this.onDeleteBot,
    this.onResetBots,
  });

  @override
  State<BotSelection> createState() => _BotSelectionState();
}

class _BotSelectionState extends State<BotSelection> {
  Future<void> _confirmDeleteBot(
      BuildContext sheetContext, Bot bot, VoidCallback onDeleted) async {
    if (widget.onDeleteBot == null) return;

    final confirmed = await showDialog<bool>(
      context: sheetContext,
      builder: (dialogCtx) => AlertDialog(
        title: const Text(Languages.buttonDeleteBot),
        content: Text('${Languages.confirmDeleteBot}\n\n${bot.name}'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: const Text(Languages.buttonCancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogCtx).colorScheme.error,
              foregroundColor: Theme.of(dialogCtx).colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(dialogCtx, true),
            child: const Text(Languages.labelDelete),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await widget.onDeleteBot!(bot);
      onDeleted();
    }
  }

  Future<void> _confirmResetBots(
      BuildContext sheetContext, VoidCallback onReset) async {
    if (widget.onResetBots == null) return;

    final confirmed = await showDialog<bool>(
      context: sheetContext,
      builder: (dialogCtx) => AlertDialog(
        title: const Text(Languages.labelResetDefaultBots),
        content: const Text(Languages.confirmResetDefaultBots),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: const Text(Languages.buttonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogCtx, true),
            child: const Text(Languages.textReset),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await widget.onResetBots!();
      onReset();
    }
  }

  void _showModelSearchPicker(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _BotSelectionSheet(
        initialBots: widget.bots,
        selectedBot: widget.selectedBot,
        onSelectBot: widget.onSelectBot,
        onAddBot: widget.onAddBot,
        onEditBot: widget.onEditBot,
        onDeleteBot: widget.onDeleteBot != null
            ? (ctx, bot, onDeleted) => _confirmDeleteBot(ctx, bot, onDeleted)
            : null,
        onResetBots: widget.onResetBots != null
            ? (ctx, onReset) => _confirmResetBots(ctx, onReset)
            : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final currentBot = widget.selectedBot;
    final pricingText = currentBot?.formattedPricing ?? '';

    return Material(
      color: isDark ? scheme.surfaceContainer : scheme.surface,
      borderRadius: AppSpacing.borderRadiusMd,
      child: InkWell(
        onTap: () => _showModelSearchPicker(context),
        borderRadius: AppSpacing.borderRadiusMd,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: 10,
          ),
          decoration: BoxDecoration(
            borderRadius: AppSpacing.borderRadiusMd,
            border: Border.all(
              color: scheme.outlineVariant.withValues(alpha: 0.7),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  borderRadius: AppSpacing.borderRadiusSm,
                ),
                child: Icon(
                  botIconData(currentBot?.iconName),
                  size: 18,
                  color: scheme.onPrimaryContainer,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      currentBot?.name ?? Languages.labelSelectBot,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (currentBot != null)
                      Text(
                        pricingText.isNotEmpty
                            ? '${currentBot.model} · $pricingText'
                            : currentBot.model,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: scheme.onSurfaceVariant,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
              Icon(
                Icons.unfold_more_rounded,
                color: scheme.onSurfaceVariant,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BotSelectionSheet extends StatefulWidget {
  final List<Bot> initialBots;
  final Bot? selectedBot;
  final Function(Bot) onSelectBot;
  final VoidCallback onAddBot;
  final Function(Bot) onEditBot;
  final Future<void> Function(BuildContext, Bot, VoidCallback)? onDeleteBot;
  final Future<void> Function(BuildContext, VoidCallback)? onResetBots;

  const _BotSelectionSheet({
    required this.initialBots,
    required this.selectedBot,
    required this.onSelectBot,
    required this.onAddBot,
    required this.onEditBot,
    this.onDeleteBot,
    this.onResetBots,
  });

  @override
  State<_BotSelectionSheet> createState() => _BotSelectionSheetState();
}

class _BotSelectionSheetState extends State<_BotSelectionSheet> {
  final TextEditingController _searchController = TextEditingController();
  late List<Bot> _currentBots;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _currentBots = List<Bot>.from(widget.initialBots);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final filteredBots = _currentBots.where((bot) {
      if (_searchQuery.trim().isEmpty) return true;
      final query = _searchQuery.toLowerCase();
      return bot.name.toLowerCase().contains(query) ||
          bot.model.toLowerCase().contains(query);
    }).toList();

    return FractionallySizedBox(
      heightFactor: 0.78,
      child: Padding(
        padding: EdgeInsets.only(
          left: AppSpacing.md,
          right: AppSpacing.md,
          top: AppSpacing.sm,
          bottom: MediaQuery.of(context).viewInsets.bottom + AppSpacing.md,
        ),
        child: Column(
          children: [
            // Drag handle
            Container(
              width: 38,
              height: 4,
              margin: const EdgeInsets.only(bottom: AppSpacing.sm),
              decoration: BoxDecoration(
                color: scheme.outlineVariant,
                borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
              ),
            ),
            // Header
            Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Text(
                        Languages.textYourBots,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: scheme.primaryContainer,
                          borderRadius:
                              BorderRadius.circular(AppSpacing.radiusFull),
                        ),
                        child: Text(
                          '${filteredBots.length}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: scheme.onPrimaryContainer,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (widget.onResetBots != null)
                  IconButton(
                    icon: const Icon(Icons.restore_rounded, size: 20),
                    tooltip: Languages.labelResetDefaultBots,
                    onPressed: () => widget.onResetBots!(
                      context,
                      () {
                        if (mounted) {
                          Navigator.pop(context);
                        }
                      },
                    ),
                  ),
                FilledButton.tonalIcon(
                  onPressed: () {
                    Navigator.pop(context);
                    widget.onAddBot();
                  },
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text(Languages.buttonCreate),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    visualDensity: VisualDensity.compact,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            // Search bar
            TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: Languages.hintSearchModels,
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close_rounded, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: 12,
                ),
              ),
              onChanged: (val) => setState(() => _searchQuery = val),
            ),
            const SizedBox(height: AppSpacing.sm),
            // Curated bot list
            Expanded(
              child: filteredBots.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.smart_toy_outlined,
                            size: 44,
                            color: scheme.outline,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            Languages.textNoBotsConfigured,
                            style: TextStyle(color: scheme.onSurfaceVariant),
                          ),
                        ],
                      ),
                    )
                  : ListView.separated(
                      itemCount: filteredBots.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 6),
                      itemBuilder: (context, index) {
                        final bot = filteredBots[index];
                        final isSelected = widget.selectedBot?.id == bot.id;
                        final pricingText = bot.formattedPricing;
                        final canDelete =
                            widget.onDeleteBot != null && _currentBots.length > 1;

                        return Material(
                          color: isSelected
                              ? scheme.primaryContainer.withValues(alpha: 0.45)
                              : scheme.surfaceContainerLowest
                                  .withValues(alpha: 0.6),
                          borderRadius: AppSpacing.borderRadiusMd,
                          child: InkWell(
                            borderRadius: AppSpacing.borderRadiusMd,
                            onTap: () {
                              widget.onSelectBot(bot);
                              Navigator.pop(context);
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.sm,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: AppSpacing.borderRadiusMd,
                                border: Border.all(
                                  color: isSelected
                                      ? scheme.primary
                                      : scheme.outlineVariant
                                          .withValues(alpha: 0.5),
                                  width: isSelected ? 1.5 : 1,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 38,
                                    height: 38,
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? scheme.primary
                                          : scheme.surfaceContainerHighest,
                                      borderRadius: AppSpacing.borderRadiusSm,
                                    ),
                                    child: Icon(
                                      botIconData(bot.iconName),
                                      size: 20,
                                      color: isSelected
                                          ? scheme.onPrimary
                                          : scheme.onSurfaceVariant,
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Flexible(
                                              child: Text(
                                                bot.name,
                                                style: theme
                                                    .textTheme.titleSmall
                                                    ?.copyWith(
                                                  fontWeight: FontWeight.w600,
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                            if (bot.isFree) ...[
                                              const SizedBox(width: 6),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 6,
                                                  vertical: 1,
                                                ),
                                                decoration: BoxDecoration(
                                                  color:
                                                      scheme.secondaryContainer,
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                    AppSpacing.radiusFull,
                                                  ),
                                                ),
                                                child: Text(
                                                  Languages.labelFilterFree,
                                                  style: TextStyle(
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.w600,
                                                    color: scheme
                                                        .onSecondaryContainer,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          bot.isFree || pricingText.isEmpty
                                              ? bot.model
                                              : '${bot.model} · $pricingText',
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            color: scheme.onSurfaceVariant,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.edit_outlined,
                                        size: 19),
                                    tooltip: Languages.titleEditBot,
                                    visualDensity: VisualDensity.compact,
                                    onPressed: () {
                                      Navigator.pop(context);
                                      widget.onEditBot(bot);
                                    },
                                  ),
                                  if (canDelete)
                                    IconButton(
                                      icon: Icon(
                                        Icons.delete_outline_rounded,
                                        size: 19,
                                        color: scheme.error,
                                      ),
                                      tooltip: Languages.buttonDeleteBot,
                                      visualDensity: VisualDensity.compact,
                                      onPressed: () => widget.onDeleteBot!(
                                        context,
                                        bot,
                                        () {
                                          if (mounted) {
                                            setState(() {
                                              _currentBots.removeWhere(
                                                  (b) => b.id == bot.id);
                                            });
                                          }
                                        },
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
