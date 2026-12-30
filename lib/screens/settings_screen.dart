// lib/screens/settings_screen.dart
// Modern settings screen with grouped sections and card design

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/settings_provider.dart';
import '../services/openrouter_service.dart';
import '../languages/languages.dart';
import '../settingsvariables/default_settings_variables.dart';
import '../core/theme/app_spacing.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _apiKeyController;
  late TextEditingController _maxTokensController;
  late TextEditingController _systemPromptController;
  bool _showRawFormat = false;
  bool _isApiKeyVisible = false;
  double _temperatureValue = 0.7;

  // Reasoning effort levels: none < low < medium < high
  static const List<String> _reasoningLevels = [
    'none',
    'low',
    'medium',
    'high'
  ];
  String _reasoningEffort = 'none';
  int _reasoningEffortIndex = 0;

  String _reasoningLabel(String value) {
    switch (value) {
      case 'low':
        return Languages.textReasoningLow;
      case 'medium':
        return Languages.textReasoningMedium;
      case 'high':
        return Languages.textReasoningHigh;
      case 'none':
      default:
        return Languages.textReasoningNone;
    }
  }

  @override
  void initState() {
    super.initState();
    final settings = context.read<SettingsProvider>();
    _apiKeyController = TextEditingController(text: settings.apiKey);
    _maxTokensController =
        TextEditingController(text: settings.maxTokens.toString());
    _systemPromptController =
        TextEditingController(text: settings.systemPrompt);
    _showRawFormat = settings.showRawFormat;
    _temperatureValue = settings.temperature.clamp(0.0, 2.0);
    _reasoningEffort = settings.rawReasoningEffort;
    _reasoningEffortIndex = _reasoningLevels.indexOf(_reasoningEffort);
    if (_reasoningEffortIndex < 0) {
      _reasoningEffortIndex = 0;
      _reasoningEffort = 'none';
    }
  }

  @override
  void dispose() {
    _apiKeyController.dispose();
    _maxTokensController.dispose();
    _systemPromptController.dispose();
    super.dispose();
  }

  Future<void> _saveSettings() async {
    if (_formKey.currentState?.validate() != true) return;

    final settings = context.read<SettingsProvider>();
    final openRouter = context.read<OpenRouterService>();
    final trimmedKey = _apiKeyController.text.trim();
    final parsedMaxTokens =
        int.tryParse(_maxTokensController.text.trim()) ?? defaultMaxTokens;

    await settings.updateSettings(
      apiKey: trimmedKey,
      showRawFormat: _showRawFormat,
      temperature: _temperatureValue,
      maxTokens: parsedMaxTokens,
      systemPrompt: _systemPromptController.text,
      reasoningEffort: _reasoningEffort,
    );
    openRouter.initialize(trimmedKey);

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(Languages.msgSettingsSaved),
        duration: Duration(seconds: 2),
      ),
    );
    Navigator.pop(context);
  }

  Future<void> _resetSettings() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(Languages.textReset),
        content: const Text(Languages.textResetConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text(Languages.textNo),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            child: const Text(Languages.textYes),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      final settings = context.read<SettingsProvider>();
      final openRouter = context.read<OpenRouterService>();
      await settings.resetToDefaults();
      openRouter.initialize('');
      if (!mounted) return;
      setState(() {
        _apiKeyController.text = '';
        _temperatureValue = defaultTemperature;
        _maxTokensController.text = defaultMaxTokens.toString();
        _systemPromptController.text = defaultSystemPrompt;
        _showRawFormat = false;
        _reasoningEffort = 'none';
        _reasoningEffortIndex = 0;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final hasKey = _apiKeyController.text.trim().isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: const Text(Languages.textSettings),
        centerTitle: true,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.xs),
            child: FilledButton.tonalIcon(
              onPressed: _saveSettings,
              icon: const Icon(Icons.check_rounded, size: 18),
              label: const Text(Languages.textSave),
              style: FilledButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 14),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            children: [
              // API Section
              _buildSectionHeader(
                context,
                icon: Icons.key_rounded,
                title: Languages.labelApiConfig,
                trailing: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: hasKey
                        ? scheme.secondaryContainer
                        : scheme.errorContainer.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
                  ),
                  child: Text(
                    hasKey
                        ? Languages.labelApiConnected
                        : Languages.labelApiNotConfigured,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: hasKey
                          ? scheme.onSecondaryContainer
                          : scheme.onErrorContainer,
                    ),
                  ),
                ),
              ),
              _buildCard(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: TextFormField(
                    controller: _apiKeyController,
                    obscureText: !_isApiKeyVisible,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      labelText: Languages.textApiKey,
                      hintText: Languages.textApiKeyHint,
                      helperText: Languages.apiKeyInfo,
                      prefixIcon: const Icon(Icons.vpn_key_outlined),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _isApiKeyVisible
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                        ),
                        onPressed: () {
                          setState(() => _isApiKeyVisible = !_isApiKeyVisible);
                        },
                      ),
                    ),
                    validator: (value) {
                      final trimmed = value?.trim() ?? '';
                      if (trimmed.isNotEmpty && !trimmed.startsWith('sk-')) {
                        return Languages.errorInvalidApiKey;
                      }
                      return null;
                    },
                  ),
                ),
              ),

              const SizedBox(height: AppSpacing.lg),

              // Display Section
              _buildSectionHeader(
                context,
                icon: Icons.palette_outlined,
                title: Languages.labelDisplay,
              ),
              _buildCard(
                child: Column(
                  children: [
                    Consumer<SettingsProvider>(
                      builder: (context, settings, _) {
                        return _buildSettingsTile(
                          title: Languages.labelMaterialYou,
                          subtitle: Languages.labelMaterialYouDesc,
                          trailing: Switch.adaptive(
                            value: settings.useDynamicColors,
                            onChanged: (value) {
                              settings.setUseDynamicColors(value);
                            },
                          ),
                        );
                      },
                    ),
                    const Divider(height: 1),
                    _buildSettingsTile(
                      title: Languages.textShowRawFormat,
                      subtitle: Languages.textShowRawFormatDesc,
                      trailing: Switch.adaptive(
                        value: _showRawFormat,
                        onChanged: (value) {
                          setState(() => _showRawFormat = value);
                        },
                      ),
                    ),
                    const Divider(height: 1),
                    Consumer<SettingsProvider>(
                      builder: (context, settings, _) {
                        return _buildSettingsTile(
                          title: Languages.labelThemeMode,
                          subtitle: Languages.labelThemeModeDesc,
                          trailing: SegmentedButton<ThemeMode>(
                            segments: const [
                              ButtonSegment(
                                value: ThemeMode.system,
                                icon: Icon(Icons.brightness_auto, size: 16),
                              ),
                              ButtonSegment(
                                value: ThemeMode.light,
                                icon: Icon(Icons.light_mode, size: 16),
                              ),
                              ButtonSegment(
                                value: ThemeMode.dark,
                                icon: Icon(Icons.dark_mode, size: 16),
                              ),
                            ],
                            selected: {settings.themeMode},
                            onSelectionChanged: (Set<ThemeMode> modes) {
                              settings.setThemeMode(modes.first);
                            },
                            showSelectedIcon: false,
                            style: const ButtonStyle(
                              visualDensity: VisualDensity.compact,
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),

              const SizedBox(height: AppSpacing.lg),

              // Model Settings Section
              _buildSectionHeader(
                context,
                icon: Icons.tune_rounded,
                title: Languages.labelModelSettings,
              ),
              _buildCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.md,
                        AppSpacing.md,
                        AppSpacing.md,
                        0,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            Languages.textTemperature,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          _buildValueBadge(
                              context, _temperatureValue.toStringAsFixed(1)),
                        ],
                      ),
                    ),
                    Slider(
                      value: _temperatureValue,
                      min: 0,
                      max: 2,
                      divisions: 20,
                      label: _temperatureValue.toStringAsFixed(1),
                      onChanged: (value) {
                        setState(() => _temperatureValue = value);
                      },
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                      ),
                      child: Text(
                        Languages.textTemperatureDesc,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    const Divider(height: 1),
                    Padding(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: TextFormField(
                        controller: _maxTokensController,
                        decoration: const InputDecoration(
                          labelText: Languages.textMaxTokens,
                          helperText: Languages.textMaxTokensDesc,
                          prefixIcon: Icon(Icons.format_list_numbered_rounded),
                        ),
                        keyboardType: TextInputType.number,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return Languages.errorMaxTokensEmpty;
                          }
                          final maxTokens = int.tryParse(value.trim());
                          if (maxTokens == null || maxTokens <= 0) {
                            return Languages.errorMaxTokensPositive;
                          }
                          return null;
                        },
                      ),
                    ),
                    const Divider(height: 1),
                    Padding(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  Languages.textReasoningEffort,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              _buildValueBadge(
                                  context, _reasoningLabel(_reasoningEffort)),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Slider(
                            value: _reasoningEffortIndex.toDouble(),
                            min: 0,
                            max: 3,
                            divisions: 3,
                            label: _reasoningLabel(_reasoningEffort),
                            onChanged: (value) {
                              setState(() {
                                _reasoningEffortIndex = value.round();
                                _reasoningEffort =
                                    _reasoningLevels[_reasoningEffortIndex];
                              });
                            },
                          ),
                          Text(
                            Languages.textReasoningEffortDesc,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: AppSpacing.lg),

              // System Prompt Section
              _buildSectionHeader(
                context,
                icon: Icons.psychology_outlined,
                title: Languages.textSystemPrompt,
              ),
              _buildCard(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: TextFormField(
                    controller: _systemPromptController,
                    decoration: const InputDecoration(
                      labelText: Languages.textSystemPrompt,
                      helperText: Languages.textSystemPromptDesc,
                      alignLabelWithHint: true,
                    ),
                    maxLines: 4,
                  ),
                ),
              ),

              const SizedBox(height: AppSpacing.xl),

              // Reset Button
              Center(
                child: OutlinedButton.icon(
                  onPressed: _resetSettings,
                  icon: Icon(Icons.restore_rounded, color: scheme.error),
                  label: Text(
                    Languages.textReset,
                    style: TextStyle(color: scheme.error),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(
                      color: scheme.error.withValues(alpha: 0.5),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: AppSpacing.borderRadiusMd,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: AppSpacing.xxl),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildValueBadge(BuildContext context, String value) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 3,
      ),
      decoration: BoxDecoration(
        color: scheme.primaryContainer,
        borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
      ),
      child: Text(
        value,
        style: TextStyle(
          color: scheme.onPrimaryContainer,
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildSectionHeader(
    BuildContext context, {
    required IconData icon,
    required String title,
    Widget? trailing,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(
        left: AppSpacing.xs,
        right: AppSpacing.xs,
        bottom: AppSpacing.sm,
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: scheme.primaryContainer.withValues(alpha: 0.7),
              borderRadius: AppSpacing.borderRadiusSm,
            ),
            child: Icon(icon, size: 16, color: scheme.onPrimaryContainer),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: scheme.primary,
              ),
            ),
          ),
          if (trailing != null) trailing,
        ],
      ),
    );
  }

  Widget _buildCard({required Widget child}) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? scheme.surfaceContainer : scheme.surface,
        borderRadius: AppSpacing.borderRadiusLg,
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: isDark ? 0.5 : 0.7),
        ),
      ),
      child: child,
    );
  }

  Widget _buildSettingsTile({
    required String title,
    required String subtitle,
    required Widget trailing,
  }) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          trailing,
        ],
      ),
    );
  }
}
