// Default location: lib/widgets/bot_editor_dialog.dart
// Dialog for creating and editing bot configurations

import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../models/bot.dart';
import '../languages/languages.dart';
import '../core/theme/app_spacing.dart';
import 'bot_selection.dart';

class BotEditorDialog extends StatefulWidget {
  final Bot? bot;
  final List<String> availableModels;
  final List<Bot> catalogModels;
  final Function(Bot)? onSave;
  final Future<void> Function(Bot)? onDelete;

  const BotEditorDialog({
    super.key,
    this.bot,
    this.availableModels = const [],
    this.catalogModels = const [],
    this.onSave,
    this.onDelete,
  });

  @override
  State<BotEditorDialog> createState() => _BotEditorDialogState();
}

class _BotEditorDialogState extends State<BotEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _systemPromptController;
  late List<Bot> _modelCatalog;
  late String _selectedModel;
  double? _selectedPromptPrice;
  double? _selectedCompletionPrice;
  double _temperature = 0.7;
  double _maxTokens = 2048;
  String _selectedIcon = 'smart_toy';

  static const double _minMaxTokens = 256;
  static const double _maxMaxTokens = 32768;

  static const List<String> _iconOptions = [
    'smart_toy',
    'auto_awesome',
    'chat',
    'edit',
    'code',
    'psychology',
    'science',
    'school',
  ];

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.bot?.name ?? '');
    _systemPromptController =
        TextEditingController(text: widget.bot?.systemPrompt ?? '');

    // Build deduplicated searchable model catalog (OpenRouter catalog first,
    // then fallback string models so offline editing also works smoothly).
    final seen = <String>{};
    _modelCatalog = [];
    for (final m in widget.catalogModels) {
      final slug = m.model.trim();
      if (slug.isNotEmpty && seen.add(slug)) {
        _modelCatalog.add(m);
      }
    }
    for (final raw in widget.availableModels) {
      final slug = raw.trim();
      if (slug.isNotEmpty && seen.add(slug)) {
        _modelCatalog.add(Bot(id: slug, name: slug, model: slug));
      }
    }

    final initialModel = widget.bot?.model.trim();
    if (initialModel != null && initialModel.isNotEmpty) {
      if (!seen.contains(initialModel)) {
        _modelCatalog.insert(
          0,
          Bot(
            id: initialModel,
            name: widget.bot?.name ?? initialModel,
            model: initialModel,
            promptPrice: widget.bot?.promptPrice,
            completionPrice: widget.bot?.completionPrice,
          ),
        );
      }
      _selectedModel = initialModel;
      _selectedPromptPrice = widget.bot?.promptPrice;
      _selectedCompletionPrice = widget.bot?.completionPrice;
    } else if (_modelCatalog.isNotEmpty) {
      final first = _modelCatalog.first;
      _selectedModel = first.model;
      _selectedPromptPrice = first.promptPrice;
      _selectedCompletionPrice = first.completionPrice;
    } else {
      _selectedModel = 'openai/gpt-4o-mini';
      _modelCatalog = [
        const Bot(
          id: 'openai/gpt-4o-mini',
          name: 'GPT-4o Mini',
          model: 'openai/gpt-4o-mini',
        ),
      ];
    }

    _temperature = (widget.bot?.temperature ?? 0.7).clamp(0.0, 2.0);
    _maxTokens = (widget.bot?.maxTokens ?? 2048)
        .toDouble()
        .clamp(_minMaxTokens, _maxMaxTokens);
    _selectedIcon = widget.bot?.iconName ?? 'smart_toy';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _systemPromptController.dispose();
    super.dispose();
  }

  Bot? get _selectedCatalogEntry =>
      _modelCatalog.where((m) => m.model == _selectedModel).firstOrNull;

  Future<void> _openModelSearchSheet() async {
    final picked = await showModalBottomSheet<Bot>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _ModelCatalogPickerSheet(
        modelCatalog: _modelCatalog,
        selectedModel: _selectedModel,
      ),
    );

    if (picked != null && mounted) {
      setState(() {
        _selectedModel = picked.model;
        _selectedPromptPrice = picked.promptPrice;
        _selectedCompletionPrice = picked.completionPrice;
        if (widget.bot == null && _nameController.text.trim().isEmpty) {
          _nameController.text = picked.name;
        }
      });
    }
  }

  void _saveBot() {
    if (_formKey.currentState?.validate() != true) return;

    final promptText = _systemPromptController.text.trim();
    final savedBot = Bot(
      id: widget.bot?.id ?? const Uuid().v4(),
      name: _nameController.text.trim(),
      model: _selectedModel,
      description: widget.bot?.description,
      systemPrompt: promptText.isEmpty ? null : promptText,
      temperature: _temperature,
      maxTokens: _maxTokens.round(),
      iconName: _selectedIcon,
      promptPrice: _selectedPromptPrice,
      completionPrice: _selectedCompletionPrice,
    );

    widget.onSave?.call(savedBot);
    Navigator.pop(context, savedBot);
  }

  Future<void> _confirmDelete() async {
    final bot = widget.bot;
    if (bot == null || widget.onDelete == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(Languages.buttonDeleteBot),
        content: const Text(Languages.confirmDeleteBot),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text(Languages.buttonCancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Theme.of(ctx).colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(Languages.labelDelete),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await widget.onDelete!(bot);
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isNewBot = widget.bot == null;
    final title = isNewBot ? Languages.titleCreateBot : Languages.titleEditBot;
    final catalogMatch = _selectedCatalogEntry;
    final pricingText = catalogMatch?.formattedPricing ?? '';

    return AlertDialog(
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: scheme.primaryContainer,
              borderRadius: AppSpacing.borderRadiusSm,
            ),
            child: Icon(
              botIconData(_selectedIcon),
              size: 20,
              color: scheme.onPrimaryContainer,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              title,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: Languages.labelBotName,
                    hintText: Languages.hintBotName,
                  ),
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) {
                      return Languages.errorBotName;
                    }
                    return null;
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  Languages.labelModel,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 6),
                InkWell(
                  borderRadius: AppSpacing.borderRadiusMd,
                  onTap: _openModelSearchSheet,
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search_rounded),
                      suffixIcon: Icon(Icons.unfold_more_rounded),
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                        vertical: 12,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _selectedModel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (pricingText.isNotEmpty)
                          Text(
                            pricingText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.5,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  Languages.labelIcon,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _iconOptions.map((iconName) {
                    final isSelected = _selectedIcon == iconName;
                    return InkWell(
                      borderRadius: AppSpacing.borderRadiusSm,
                      onTap: () => setState(() => _selectedIcon = iconName),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: isSelected
                              ? scheme.primaryContainer
                              : scheme.surfaceContainerHighest
                                  .withValues(alpha: 0.6),
                          borderRadius: AppSpacing.borderRadiusSm,
                          border: Border.all(
                            color: isSelected
                                ? scheme.primary
                                : Colors.transparent,
                            width: 1.5,
                          ),
                        ),
                        child: Icon(
                          botIconData(iconName),
                          size: 20,
                          color: isSelected
                              ? scheme.onPrimaryContainer
                              : scheme.onSurfaceVariant,
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  controller: _systemPromptController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: Languages.labelSystemPrompt,
                    hintText: Languages.hintSystemPrompt,
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      Languages.textTemperature,
                      style: theme.textTheme.titleSmall,
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: scheme.primaryContainer,
                        borderRadius: AppSpacing.borderRadiusSm,
                      ),
                      child: Text(
                        _temperature.toStringAsFixed(1),
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: scheme.onPrimaryContainer,
                        ),
                      ),
                    ),
                  ],
                ),
                Slider(
                  value: _temperature,
                  min: 0.0,
                  max: 2.0,
                  divisions: 20,
                  onChanged: (val) => setState(() => _temperature = val),
                ),
                const SizedBox(height: AppSpacing.xs),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      Languages.textMaxTokens,
                      style: theme.textTheme.titleSmall,
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: scheme.primaryContainer,
                        borderRadius: AppSpacing.borderRadiusSm,
                      ),
                      child: Text(
                        '${_maxTokens.round()}',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: scheme.onPrimaryContainer,
                        ),
                      ),
                    ),
                  ],
                ),
                Slider(
                  value: _maxTokens,
                  min: _minMaxTokens,
                  max: _maxMaxTokens,
                  divisions: 127,
                  onChanged: (val) => setState(() => _maxTokens = val),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        if (!isNewBot && widget.onDelete != null)
          TextButton.icon(
            onPressed: _confirmDelete,
            icon: Icon(Icons.delete_outline_rounded,
                size: 18, color: scheme.error),
            label: Text(
              Languages.labelDelete,
              style: TextStyle(color: scheme.error),
            ),
          ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text(Languages.buttonCancel),
        ),
        FilledButton(
          onPressed: _saveBot,
          child:
              Text(isNewBot ? Languages.buttonCreate : Languages.buttonUpdate),
        ),
      ],
    );
  }
}

class _ModelCatalogPickerSheet extends StatefulWidget {
  final List<Bot> modelCatalog;
  final String selectedModel;

  const _ModelCatalogPickerSheet({
    required this.modelCatalog,
    required this.selectedModel,
  });

  @override
  State<_ModelCatalogPickerSheet> createState() =>
      _ModelCatalogPickerSheetState();
}

class _ModelCatalogPickerSheetState extends State<_ModelCatalogPickerSheet> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  bool _onlyFree = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final trimmedQuery = _query.trim();
    final lowerQuery = trimmedQuery.toLowerCase();

    final filtered = widget.modelCatalog.where((entry) {
      if (_onlyFree && !entry.isFree) return false;
      if (lowerQuery.isEmpty) return true;
      return entry.model.toLowerCase().contains(lowerQuery) ||
          entry.name.toLowerCase().contains(lowerQuery);
    }).toList();

    final hasExactMatch = trimmedQuery.isNotEmpty &&
        widget.modelCatalog.any((e) => e.model.toLowerCase() == lowerQuery);

    return FractionallySizedBox(
      heightFactor: 0.85,
      child: Padding(
        padding: EdgeInsets.only(
          left: AppSpacing.md,
          right: AppSpacing.md,
          top: AppSpacing.sm,
          bottom: MediaQuery.of(context).viewInsets.bottom + AppSpacing.md,
        ),
        child: Column(
          children: [
            Container(
              width: 38,
              height: 4,
              margin: const EdgeInsets.only(bottom: AppSpacing.sm),
              decoration: BoxDecoration(
                color: scheme.outlineVariant,
                borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: Text(
                    Languages.titleSelectModel,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
                  ),
                  child: Text(
                    '${filtered.length}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: scheme.onPrimaryContainer,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: Languages.hintSearchOpenRouterModels,
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close_rounded, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                      )
                    : null,
              ),
              onChanged: (val) => setState(() => _query = val),
            ),
            const SizedBox(height: AppSpacing.xs),
            Row(
              children: [
                ChoiceChip(
                  label: const Text(Languages.labelFilterAll),
                  selected: !_onlyFree,
                  showCheckmark: false,
                  visualDensity: VisualDensity.compact,
                  onSelected: (_) => setState(() => _onlyFree = false),
                ),
                const SizedBox(width: AppSpacing.xs),
                ChoiceChip(
                  label: const Text(Languages.labelFilterFree),
                  selected: _onlyFree,
                  showCheckmark: false,
                  visualDensity: VisualDensity.compact,
                  onSelected: (_) => setState(() => _onlyFree = true),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            if (trimmedQuery.isNotEmpty && !hasExactMatch)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                child: ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: AppSpacing.borderRadiusMd,
                    side: BorderSide(
                      color: scheme.primary.withValues(alpha: 0.4),
                    ),
                  ),
                  tileColor: scheme.primaryContainer.withValues(alpha: 0.25),
                  leading: Icon(Icons.add_circle_outline_rounded,
                      color: scheme.primary),
                  title: Text(
                    '${Languages.labelUseCustomModel}: $trimmedQuery',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  onTap: () {
                    Navigator.pop(
                      context,
                      Bot(
                        id: trimmedQuery,
                        name: trimmedQuery,
                        model: trimmedQuery,
                      ),
                    );
                  },
                ),
              ),
            Expanded(
              child: ListView.separated(
                itemCount: filtered.length,
                separatorBuilder: (_, __) => const SizedBox(height: 6),
                itemBuilder: (context, index) {
                  final entry = filtered[index];
                  final isSelected = entry.model == widget.selectedModel;
                  final pricing = entry.formattedPricing;

                  return Material(
                    color: isSelected
                        ? scheme.primaryContainer.withValues(alpha: 0.45)
                        : scheme.surfaceContainerLowest.withValues(alpha: 0.7),
                    borderRadius: AppSpacing.borderRadiusMd,
                    child: InkWell(
                      borderRadius: AppSpacing.borderRadiusMd,
                      onTap: () => Navigator.pop(context, entry),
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
                                : scheme.outlineVariant.withValues(alpha: 0.5),
                            width: isSelected ? 1.5 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          entry.name,
                                          style: theme.textTheme.titleSmall
                                              ?.copyWith(
                                            fontWeight: FontWeight.w600,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      if (entry.isFree) ...[
                                        const SizedBox(width: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 1,
                                          ),
                                          decoration: BoxDecoration(
                                            color: scheme.secondaryContainer,
                                            borderRadius: BorderRadius.circular(
                                              AppSpacing.radiusFull,
                                            ),
                                          ),
                                          child: Text(
                                            Languages.labelFilterFree,
                                            style: TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w600,
                                              color:
                                                  scheme.onSecondaryContainer,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    entry.isFree || pricing.isEmpty
                                        ? entry.model
                                        : '${entry.model} · $pricing',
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
                            if (isSelected)
                              Icon(
                                Icons.check_circle_rounded,
                                size: 18,
                                color: scheme.primary,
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
