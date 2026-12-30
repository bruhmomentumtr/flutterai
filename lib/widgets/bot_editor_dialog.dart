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
  final Function(Bot)? onSave;
  final Future<void> Function(Bot)? onDelete;

  const BotEditorDialog({
    super.key,
    this.bot,
    this.availableModels = const [],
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
  late List<String> _uniqueModels;
  late String _selectedModel;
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

    final seen = <String>{};
    _uniqueModels = [
      for (final m in widget.availableModels)
        if (m.trim().isNotEmpty && seen.add(m.trim())) m.trim(),
    ];

    final initialModel = widget.bot?.model.trim();
    if (initialModel != null && initialModel.isNotEmpty) {
      if (!seen.contains(initialModel)) {
        _uniqueModels.insert(0, initialModel);
      }
      _selectedModel = initialModel;
    } else if (_uniqueModels.isNotEmpty) {
      _selectedModel = _uniqueModels.first;
    } else {
      _selectedModel = 'openai/gpt-4o-mini';
      _uniqueModels = [_selectedModel];
    }

    _temperature = (widget.bot?.temperature ?? 0.7).clamp(0.0, 2.0);
    _maxTokens =
        (widget.bot?.maxTokens ?? 2048).toDouble().clamp(_minMaxTokens, _maxMaxTokens);
    _selectedIcon = widget.bot?.iconName ?? 'smart_toy';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _systemPromptController.dispose();
    super.dispose();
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
      promptPrice: widget.bot?.promptPrice,
      completionPrice: widget.bot?.completionPrice,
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
                DropdownButtonFormField<String>(
                  initialValue: _selectedModel,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: Languages.labelModel,
                  ),
                  items: _uniqueModels
                      .map(
                        (m) => DropdownMenuItem(
                          value: m,
                          child: Text(
                            m,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setState(() => _selectedModel = val);
                    }
                  },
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
