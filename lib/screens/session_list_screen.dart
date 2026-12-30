// lib/screens/session_list_screen.dart
// Modern session list screen with card-based layout

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/chat_provider.dart';
import '../models/message.dart';
import '../languages/languages.dart';
import '../core/theme/app_spacing.dart';

class SessionListScreen extends StatefulWidget {
  const SessionListScreen({super.key});

  @override
  State<SessionListScreen> createState() => _SessionListScreenState();
}

class _SessionListScreenState extends State<SessionListScreen> {
  bool _isSelectionMode = false;
  Set<String> _selectedSessions = {};
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _toggleSelectionMode() {
    setState(() {
      _isSelectionMode = !_isSelectionMode;
      _selectedSessions.clear();
    });
  }

  void _toggleSessionSelection(String sessionId) {
    setState(() {
      if (_selectedSessions.contains(sessionId)) {
        _selectedSessions.remove(sessionId);
      } else {
        _selectedSessions.add(sessionId);
      }
    });
  }

  Future<void> _deleteSelectedSessions(BuildContext context) async {
    if (_selectedSessions.isEmpty) return;

    final chatProvider = Provider.of<ChatProvider>(context, listen: false);
    final idsToDelete = Set<String>.from(_selectedSessions);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text(Languages.titleDeleteSessions),
        content: Text(
          '${idsToDelete.length} ${Languages.confirmDeleteSessions}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text(Languages.labelCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
              foregroundColor: Theme.of(dialogContext).colorScheme.onError,
            ),
            child: const Text(Languages.labelDelete),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await chatProvider.deleteSessions(idsToDelete);
      if (!mounted) return;
      setState(() {
        _selectedSessions.clear();
        _isSelectionMode = false;
      });
    }
  }

  String _deriveSessionTitle(List<Message> messages, int index) {
    if (messages.isEmpty) return Languages.labelNewSession;

    for (final msg in messages) {
      if (msg.title != null && msg.title!.trim().isNotEmpty) {
        return msg.title!.trim();
      }
    }

    final firstUser =
        messages.where((m) => m.role == MessageRole.user).firstOrNull;
    final sourceText = (firstUser?.content ?? messages.first.content)
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (sourceText.isEmpty) {
      return '${Languages.labelSessionFallback} ${index + 1}';
    }
    return sourceText.length > 48
        ? '${sourceText.substring(0, 48)}...'
        : sourceText;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: _isSelectionMode
            ? Text(
                '${_selectedSessions.length} ${Languages.labelSelectedSessions}')
            : const Text(Languages.titleSessionList),
        centerTitle: true,
        actions: [
          if (_isSelectionMode) ...[
            IconButton(
              icon: const Icon(Icons.select_all_rounded),
              tooltip: Languages.tooltipSelectAll,
              onPressed: () {
                final chatProvider =
                    Provider.of<ChatProvider>(context, listen: false);
                setState(() {
                  _selectedSessions = Set.from(chatProvider.sessionIds);
                });
              },
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline_rounded),
              tooltip: Languages.tooltipDeleteSelected,
              onPressed: _selectedSessions.isEmpty
                  ? null
                  : () => _deleteSelectedSessions(context),
            ),
          ] else ...[
            Consumer<ChatProvider>(
              builder: (context, chatProvider, _) => IconButton(
                icon: const Icon(Icons.delete_sweep_outlined),
                tooltip: Languages.tooltipDeleteSessions,
                onPressed: chatProvider.sessionIds.isEmpty
                    ? null
                    : _toggleSelectionMode,
              ),
            ),
          ],
        ],
        leading: _isSelectionMode
            ? IconButton(
                icon: const Icon(Icons.close_rounded),
                onPressed: _toggleSelectionMode,
              )
            : null,
      ),
      floatingActionButton: !_isSelectionMode
          ? FloatingActionButton.extended(
              onPressed: () {
                Provider.of<ChatProvider>(context, listen: false)
                    .createNewSession();
                Navigator.pop(context);
              },
              icon: const Icon(Icons.add_rounded),
              label: const Text(Languages.tooltipNewChat),
            )
          : null,
      body: SafeArea(
        top: false,
        child: Consumer<ChatProvider>(
          builder: (context, chatProvider, child) {
            final allSessionIds = chatProvider.sessionIds;
            final sessions = chatProvider.sessions;
            final currentSessionId = chatProvider.currentSessionId;

            if (allSessionIds.isEmpty) {
              return _buildEmptyState(theme);
            }

            final query = _searchQuery.trim().toLowerCase();
            final filteredIds = query.isEmpty
                ? allSessionIds
                : allSessionIds.where((id) {
                    final msgs = sessions[id] ?? [];
                    return msgs.any((m) =>
                        m.content.toLowerCase().contains(query) ||
                        (m.title?.toLowerCase().contains(query) ?? false));
                  }).toList();

            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.xs,
                    AppSpacing.md,
                    AppSpacing.sm,
                  ),
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: Languages.hintSearchSessions,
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
                ),
                Expanded(
                  child: filteredIds.isEmpty
                      ? _buildEmptyState(theme)
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.md,
                            0,
                            AppSpacing.md,
                            88,
                          ),
                          itemCount: filteredIds.length,
                          itemBuilder: (context, index) {
                            final sessionId = filteredIds[index];
                            final messages = sessions[sessionId] ?? [];
                            final isSelected =
                                _selectedSessions.contains(sessionId);
                            final isActive = sessionId == currentSessionId;

                            final sessionTitle =
                                _deriveSessionTitle(messages, index);
                            String sessionPreview = '';
                            String formattedDate = '';
                            final int messageCount = messages.length;

                            if (messages.isNotEmpty) {
                              final lastMsg = messages.last;
                              final cleaned = lastMsg.content
                                  .replaceAll(RegExp(r'\s+'), ' ')
                                  .trim();
                              sessionPreview = cleaned.length > 72
                                  ? '${cleaned.substring(0, 72)}...'
                                  : cleaned;
                              formattedDate =
                                  _formatMessageDate(lastMsg.timestamp);
                            }

                            return Padding(
                              padding:
                                  const EdgeInsets.only(bottom: AppSpacing.sm),
                              child: _buildSessionCard(
                                context: context,
                                sessionId: sessionId,
                                title: sessionTitle,
                                preview: sessionPreview,
                                date: formattedDate,
                                messageCount: messageCount,
                                isActive: isActive,
                                isSelected: isSelected,
                                isSelectionMode: _isSelectionMode,
                                onTap: () {
                                  if (_isSelectionMode) {
                                    _toggleSessionSelection(sessionId);
                                  } else {
                                    chatProvider.switchSession(sessionId);
                                    Navigator.pop(context);
                                  }
                                },
                                onLongPress: () {
                                  if (!_isSelectionMode) {
                                    _toggleSelectionMode();
                                    _toggleSessionSelection(sessionId);
                                  }
                                },
                                onDelete: () {
                                  chatProvider.deleteSession(sessionId);
                                },
                              ),
                            );
                          },
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildEmptyState(ThemeData theme) {
    final scheme = theme.colorScheme;
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: scheme.primaryContainer.withValues(alpha: 0.65),
            ),
            child: Icon(
              Icons.chat_bubble_outline_rounded,
              size: 36,
              color: scheme.onPrimaryContainer,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            Languages.labelNoSessions,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            Languages.labelStartNewChat,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSessionCard({
    required BuildContext context,
    required String sessionId,
    required String title,
    required String preview,
    required String date,
    required int messageCount,
    required bool isActive,
    required bool isSelected,
    required bool isSelectionMode,
    required VoidCallback onTap,
    required VoidCallback onLongPress,
    required VoidCallback onDelete,
  }) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Dismissible(
      key: ValueKey(sessionId),
      direction:
          isSelectionMode ? DismissDirection.none : DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: AppSpacing.lg),
        decoration: BoxDecoration(
          color: scheme.error,
          borderRadius: AppSpacing.borderRadiusLg,
        ),
        child: Icon(Icons.delete_outline_rounded, color: scheme.onError),
      ),
      confirmDismiss: (direction) async {
        return await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text(Languages.titleDeleteSession),
            content: const Text(Languages.confirmDeleteSession),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text(Languages.labelCancel),
              ),
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                style: FilledButton.styleFrom(
                  backgroundColor: Theme.of(dialogContext).colorScheme.error,
                  foregroundColor: Theme.of(dialogContext).colorScheme.onError,
                ),
                child: const Text(Languages.labelDelete),
              ),
            ],
          ),
        );
      },
      onDismissed: (direction) => onDelete(),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          borderRadius: AppSpacing.borderRadiusLg,
          child: AnimatedContainer(
            duration: AppSpacing.animFast,
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: isSelected
                  ? scheme.primaryContainer.withValues(alpha: 0.45)
                  : (isActive
                      ? scheme.primaryContainer.withValues(alpha: 0.2)
                      : (isDark ? scheme.surfaceContainer : scheme.surface)),
              borderRadius: AppSpacing.borderRadiusLg,
              border: Border.all(
                color: isActive || isSelected
                    ? scheme.primary
                    : scheme.outlineVariant.withValues(alpha: 0.65),
                width: isActive || isSelected ? 1.5 : 1,
              ),
            ),
            child: Row(
              children: [
                if (isSelectionMode) ...[
                  Checkbox(
                    value: isSelected,
                    onChanged: (_) => onTap(),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                ],
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: isActive
                        ? scheme.primary
                        : scheme.surfaceContainerHighest,
                    borderRadius: AppSpacing.borderRadiusMd,
                  ),
                  child: Icon(
                    Icons.chat_rounded,
                    color: isActive
                        ? scheme.onPrimary
                        : scheme.onSurfaceVariant,
                    size: 20,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              title,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: isActive
                                    ? FontWeight.w700
                                    : FontWeight.w600,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (isActive) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: scheme.primary,
                                borderRadius: BorderRadius.circular(
                                    AppSpacing.radiusFull),
                              ),
                              child: Text(
                                Languages.labelActive,
                                style: TextStyle(
                                  color: scheme.onPrimary,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        preview.isEmpty ? Languages.textNoMessages : preview,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Icon(
                            Icons.schedule_rounded,
                            size: 12,
                            color: scheme.onSurfaceVariant.withValues(alpha: 0.7),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            date.isEmpty ? Languages.labelJustNow : date,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant
                                  .withValues(alpha: 0.8),
                              fontSize: 11,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Icon(
                            Icons.message_outlined,
                            size: 12,
                            color: scheme.onSurfaceVariant.withValues(alpha: 0.7),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '$messageCount ${Languages.labelMessagesCount}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant
                                  .withValues(alpha: 0.8),
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (!isSelectionMode)
                  Icon(
                    Icons.chevron_right_rounded,
                    color: scheme.onSurfaceVariant.withValues(alpha: 0.6),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _formatMessageDate(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final msgDay = DateTime(date.year, date.month, date.day);
    final dayDiff = today.difference(msgDay).inDays;

    if (dayDiff == 0) {
      return DateFormat.Hm().format(date);
    } else if (dayDiff == 1) {
      return Languages.labelYesterday;
    } else if (dayDiff > 1 && dayDiff < 7) {
      return DateFormat.E().format(date);
    } else {
      return DateFormat.yMd().format(date);
    }
  }
}
