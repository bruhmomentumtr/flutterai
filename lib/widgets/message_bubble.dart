// Default location: lib/widgets/message_bubble.dart
// Message bubble widget with animation, markdown, latex and token cost display

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:provider/provider.dart';
import 'package:markdown/markdown.dart' as md;

import '../models/message.dart';
import '../providers/settings_provider.dart';
import '../languages/languages.dart';
import '../core/theme/app_spacing.dart';
import 'markdown_latex_extension.dart';

class MessageBubble extends StatefulWidget {
  final Message message;

  const MessageBubble({
    super.key,
    required this.message,
  });

  @override
  State<MessageBubble> createState() => _MessageBubbleState();
}

class _MessageBubbleState extends State<MessageBubble> {
  bool _isThinkingExpanded = false;
  bool _copied = false;

  Future<void> _copyContent() async {
    await Clipboard.setData(ClipboardData(text: widget.message.content));
    if (!mounted) return;
    setState(() => _copied = true);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(Languages.msgCopiedToClipboard),
        duration: Duration(seconds: 2),
      ),
    );
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() => _copied = false);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final message = widget.message;
    final isUser = message.role == MessageRole.user;
    final isAssistant = message.role == MessageRole.assistant;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    // Reactively watch showRawFormat so toggling in Settings immediately updates bubbles
    final showRaw =
        context.select<SettingsProvider, bool>((s) => s.showRawFormat);

    final textColor = isUser ? scheme.onPrimary : scheme.onSurface;
    final codeBg = isUser
        ? scheme.onPrimary.withValues(alpha: 0.16)
        : (isDark
            ? scheme.surfaceContainerHighest
            : scheme.surfaceContainer);
    final codeTextColor = isUser ? scheme.onPrimary : scheme.onSurface;

    final maxBubbleWidth =
        MediaQuery.of(context).size.width * AppSpacing.bubbleMaxWidth;

    final bubbleRadius = BorderRadius.only(
      topLeft: const Radius.circular(AppSpacing.bubbleRadius),
      topRight: const Radius.circular(AppSpacing.bubbleRadius),
      bottomLeft: Radius.circular(isUser ? AppSpacing.bubbleRadius : 6),
      bottomRight: Radius.circular(isUser ? 6 : AppSpacing.bubbleRadius),
    );

    final hasThinking = isAssistant &&
        message.thinkingContent != null &&
        message.thinkingContent!.trim().isNotEmpty;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 6,
      ),
      child: Row(
        mainAxisAlignment:
            isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isUser) ...[
            Container(
              width: 30,
              height: 30,
              margin: const EdgeInsets.only(right: AppSpacing.xs, bottom: 20),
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
          ],
          Flexible(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxBubbleWidth),
              child: Column(
                crossAxisAlignment:
                    isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: isUser
                          ? scheme.primary
                          : (isDark
                              ? scheme.surfaceContainer
                              : scheme.surface),
                      borderRadius: bubbleRadius,
                      border: isUser
                          ? null
                          : Border.all(
                              color: scheme.outlineVariant
                                  .withValues(alpha: isDark ? 0.5 : 0.7),
                            ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black
                              .withValues(alpha: isDark ? 0.16 : 0.04),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (isUser && message.imageBase64 != null) ...[
                          _UserImagePreview(
                            base64DataUri: message.imageBase64!,
                            isUser: isUser,
                          ),
                          if (message.content.isNotEmpty)
                            const SizedBox(height: AppSpacing.sm),
                        ],
                        if (hasThinking) ...[
                          _buildThinkingSection(
                              context, message.thinkingContent!),
                          if (message.content.isNotEmpty)
                            const SizedBox(height: AppSpacing.sm),
                        ],
                        if (message.content.isNotEmpty)
                          showRaw
                              ? SelectableText(
                                  message.content,
                                  style: TextStyle(
                                    color: textColor,
                                    fontSize: 15,
                                    height: 1.45,
                                  ),
                                )
                              : MarkdownBody(
                                  data: message.content,
                                  selectable: true,
                                  extensionSet: md.ExtensionSet.gitHubFlavored,
                                  blockSyntaxes: const [
                                    LatexBlockSyntax(),
                                    DoubleDollarLatexBlockSyntax(),
                                    BracketLatexBlockSyntax(),
                                  ],
                                  inlineSyntaxes: [InlineLatexSyntax()],
                                  builders: {
                                    'latex': LatexElementBuilder(
                                        textStyle: TextStyle(color: textColor)),
                                    'inlineLatex': InlineLatexElementBuilder(
                                        textStyle: TextStyle(color: textColor)),
                                    'image': _MarkdownImageBuilder(
                                        textColor: textColor),
                                  },
                                  styleSheet: MarkdownStyleSheet.fromTheme(theme)
                                      .copyWith(
                                    p: TextStyle(
                                      color: textColor,
                                      fontSize: 15,
                                      height: 1.45,
                                    ),
                                    h1: TextStyle(
                                      color: textColor,
                                      fontSize: 21,
                                      fontWeight: FontWeight.w700,
                                    ),
                                    h2: TextStyle(
                                      color: textColor,
                                      fontSize: 19,
                                      fontWeight: FontWeight.w700,
                                    ),
                                    h3: TextStyle(
                                      color: textColor,
                                      fontSize: 17,
                                      fontWeight: FontWeight.w600,
                                    ),
                                    h4: TextStyle(
                                      color: textColor,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                    ),
                                    h5: TextStyle(
                                      color: textColor,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                    ),
                                    h6: TextStyle(
                                      color: textColor,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                    ),
                                    em: TextStyle(
                                      color: textColor,
                                      fontSize: 15,
                                      fontStyle: FontStyle.italic,
                                    ),
                                    strong: TextStyle(
                                      color: textColor,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                    ),
                                    a: TextStyle(
                                      color: isUser
                                          ? scheme.onPrimary
                                          : scheme.primary,
                                      fontSize: 15,
                                      decoration: TextDecoration.underline,
                                    ),
                                    blockquote: TextStyle(
                                      color: textColor.withValues(alpha: 0.85),
                                      fontSize: 14.5,
                                    ),
                                    blockquoteDecoration: BoxDecoration(
                                      color: codeBg.withValues(alpha: 0.5),
                                      border: Border(
                                        left: BorderSide(
                                          color: isUser
                                              ? scheme.onPrimary
                                              : scheme.primary,
                                          width: 3,
                                        ),
                                      ),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    listBullet:
                                        TextStyle(color: textColor, fontSize: 15),
                                    listIndent: 18,
                                    tableBorder: TableBorder.all(
                                      color: scheme.outlineVariant
                                          .withValues(alpha: 0.7),
                                      width: 1,
                                    ),
                                    tableHead: TextStyle(
                                      color: textColor,
                                      fontWeight: FontWeight.w600,
                                    ),
                                    tableBody: TextStyle(color: textColor),
                                    code: TextStyle(
                                      color: codeTextColor,
                                      backgroundColor: codeBg,
                                      fontFamily: 'monospace',
                                      fontSize: 13.5,
                                    ),
                                    codeblockPadding: const EdgeInsets.all(12),
                                    codeblockDecoration: BoxDecoration(
                                      color: codeBg,
                                      borderRadius: BorderRadius.circular(
                                          AppSpacing.radiusMd),
                                      border: Border.all(
                                        color: scheme.outlineVariant
                                            .withValues(alpha: 0.4),
                                      ),
                                    ),
                                  ),
                                ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),
                  _buildMetaRow(context, isAssistant),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildThinkingSection(BuildContext context, String thinking) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            onTap: () =>
                setState(() => _isThinkingExpanded = !_isThinkingExpanded),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.psychology_rounded,
                    size: 15,
                    color: scheme.primary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    Languages.labelThinkingProcess,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: scheme.primary,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    _isThinkingExpanded
                        ? Icons.expand_less_rounded
                        : Icons.expand_more_rounded,
                    size: 16,
                    color: scheme.primary,
                  ),
                ],
              ),
            ),
          ),
          if (_isThinkingExpanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
              child: SelectableText(
                thinking,
                style: TextStyle(
                  fontSize: 12.5,
                  height: 1.4,
                  color: scheme.onSurfaceVariant,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMetaRow(BuildContext context, bool isAssistant) {
    final scheme = Theme.of(context).colorScheme;
    final message = widget.message;
    final timeLabel =
        '${message.timestamp.hour.toString().padLeft(2, '0')}:${message.timestamp.minute.toString().padLeft(2, '0')}';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 6,
        runSpacing: 4,
        children: [
          Text(
            timeLabel,
            style: TextStyle(
              fontSize: 11,
              color: scheme.onSurfaceVariant.withValues(alpha: 0.75),
            ),
          ),
          if (isAssistant &&
              (message.formattedCost.isNotEmpty || message.totalTokens > 0))
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHighest.withValues(alpha: 0.75),
                borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
              ),
              child: Text(
                message.formattedCost.isNotEmpty
                    ? '${message.totalTokens} tkn · ${message.formattedCost}'
                    : '${message.totalTokens} tkn',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w500,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          if (isAssistant && message.content.isNotEmpty)
            InkWell(
              onTap: _copyContent,
              borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _copied ? Icons.check_rounded : Icons.copy_rounded,
                      size: 13,
                      color: _copied
                          ? scheme.secondary
                          : scheme.onSurfaceVariant.withValues(alpha: 0.8),
                    ),
                    const SizedBox(width: 3),
                    Text(
                      _copied ? Languages.labelCopied : Languages.labelCopy,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: _copied
                            ? scheme.secondary
                            : scheme.onSurfaceVariant.withValues(alpha: 0.8),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Renders an image attached to a user message. Decodes the base64 data URI
/// stored on the message and displays it inline within the chat bubble.
class _UserImagePreview extends StatelessWidget {
  final String base64DataUri;
  final bool isUser;

  const _UserImagePreview({
    required this.base64DataUri,
    required this.isUser,
  });

  @override
  Widget build(BuildContext context) {
    final bytes = _decodeDataUri(base64DataUri);
    if (bytes == null) {
      return const SizedBox.shrink();
    }

    return GestureDetector(
      onTap: () => _openFullScreen(context, bytes),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxHeight: 240,
            maxWidth: 300,
          ),
          child: Image.memory(
            bytes,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) {
              debugPrint('Error rendering image preview: $error');
              return Container(
                padding: const EdgeInsets.all(AppSpacing.sm),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.broken_image_outlined,
                      size: 16,
                      color: isUser ? Colors.white70 : null,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      'Image',
                      style: TextStyle(
                        fontSize: 12,
                        color: isUser ? Colors.white70 : null,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  void _openFullScreen(BuildContext context, Uint8List bytes) {
    showDialog(
      context: context,
      builder: (context) => Dialog.fullscreen(
        backgroundColor: Colors.black.withValues(alpha: 0.92),
        child: Stack(
          children: [
            Center(
              child: InteractiveViewer(
                minScale: 0.5,
                maxScale: 4.0,
                child: Image.memory(bytes),
              ),
            ),
            Positioned(
              top: 16,
              right: 16,
              child: SafeArea(
                child: IconButton.filled(
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.black54,
                    foregroundColor: Colors.white,
                  ),
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Uint8List? _decodeDataUri(String dataUri) {
    try {
      // Accept both "data:image/png;base64,XYZ" and raw "XYZ".
      final commaIndex = dataUri.indexOf(',');
      if (commaIndex < 0) {
        return base64Decode(dataUri);
      }
      final header = dataUri.substring(0, commaIndex);
      final payload = dataUri.substring(commaIndex + 1);
      if (header.contains(';base64')) {
        return base64Decode(payload);
      }
      return null;
    } catch (e) {
      debugPrint('Failed to decode image data URI: $e');
      return null;
    }
  }
}

/// Renders markdown images emitted by the assistant. Catches plain `![alt](url)`
/// references which would otherwise be omitted by flutter_markdown_plus.
class _MarkdownImageBuilder extends MarkdownElementBuilder {
  final Color textColor;

  _MarkdownImageBuilder({required this.textColor});

  @override
  Widget? visitElementAfter(md.Element element, TextStyle? preferredStyle) {
    final src = element.attributes['src'];
    final alt = element.attributes['alt'] ?? '';
    if (src == null || src.isEmpty) {
      return Text(
        alt,
        style: TextStyle(color: textColor, fontStyle: FontStyle.italic),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 280, maxWidth: 340),
          child: Image.network(
            src,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) => Text(
              alt.isNotEmpty ? alt : src,
              style: TextStyle(
                color: textColor,
                fontStyle: FontStyle.italic,
                decoration: TextDecoration.underline,
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  bool isBlockElement() => true;
}
