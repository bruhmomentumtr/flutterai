// lib/core/markdown/markdown_normalizer.dart
// Main normalizer pipeline for markdown content

import 'latex_normalizer.dart';
import 'code_block_normalizer.dart';

/// Main normalizer that processes markdown content through multiple normalizers
///
/// Pipeline order:
/// 1. Code block normalization (to protect code from other transformations)
/// 2. LaTeX normalization
/// 3. Bold/Italic normalization
/// 4. Table normalization
/// 5. List normalization
class MarkdownNormalizer {
  final LatexNormalizer _latexNormalizer = LatexNormalizer();
  final CodeBlockNormalizer _codeBlockNormalizer = CodeBlockNormalizer();

  /// Normalize markdown content through the full pipeline
  String normalize(String content) {
    if (content.isEmpty) return content;

    String result = content;

    // Step 1: Protect and normalize code blocks first
    final codeBlocks = <String, String>{};
    result = _extractCodeBlocks(result, codeBlocks);

    // Step 2: Normalize LaTeX
    result = _latexNormalizer.normalize(result);

    // Step 3: Normalize bold/italic formats
    result = _normalizeBoldItalic(result);

    // Step 4: Normalize tables
    result = _normalizeTables(result);

    // Step 5: Normalize lists
    result = _normalizeLists(result);

    // Step 6: Clean up thinking tags from Claude
    result = _cleanThinkingTags(result);

    // Step 7: Restore code blocks
    result = _restoreCodeBlocks(result, codeBlocks);

    // Step 8: Apply code block normalization to restored blocks
    result = _codeBlockNormalizer.normalize(result);

    return result;
  }

  /// Extract code blocks and replace with placeholders
  String _extractCodeBlocks(String content, Map<String, String> codeBlocks) {
    int index = 0;
    return content.replaceAllMapped(
      RegExp(r'```[\s\S]*?```', multiLine: true),
      (match) {
        final placeholder = '___CODE_BLOCK_${index}_PLACEHOLDER___';
        codeBlocks[placeholder] = match.group(0)!;
        index++;
        return placeholder;
      },
    );
  }

  /// Restore code blocks from placeholders
  String _restoreCodeBlocks(String content, Map<String, String> codeBlocks) {
    String result = content;
    codeBlocks.forEach((placeholder, code) {
      result = result.replaceAll(placeholder, code);
    });
    return result;
  }

  /// Normalize bold and italic formats without corrupting standard italics
  String _normalizeBoldItalic(String content) {
    return content;
  }

  /// Normalize table formats (only insert a separator once after a table header row)
  String _normalizeTables(String content) {
    final lines = content.split('\n');
    final result = <String>[];
    bool insideTable = false;

    bool isTableLine(String line) {
      final trimmed = line.trim();
      return trimmed.startsWith('|') && trimmed.endsWith('|') && trimmed.length > 2;
    }

    bool isSeparatorLine(String line) {
      final trimmed = line.trim();
      return RegExp(r'^\|?[\s:\-|]+\|?$').hasMatch(trimmed) &&
          trimmed.contains('-');
    }

    for (int i = 0; i < lines.length; i++) {
      final line = lines[i];
      result.add(line);

      if (isTableLine(line) && !isSeparatorLine(line)) {
        if (!insideTable) {
          insideTable = true;
          final hasNext = i + 1 < lines.length;
          if (hasNext &&
              isTableLine(lines[i + 1]) &&
              !isSeparatorLine(lines[i + 1])) {
            final columns = '|'.allMatches(line.trim()).length - 1;
            if (columns > 0) {
              result.add('|${List.filled(columns, ' --- ').join('|')}|');
            }
          }
        }
      } else if (!isSeparatorLine(line)) {
        insideTable = false;
      }
    }

    return result.join('\n');
  }

  /// Normalize list formats
  String _normalizeLists(String content) {
    String result = content;

    // Convert various unicode bullet styles to standard Markdown -
    result = result.replaceAllMapped(
      RegExp(r'^(\s*)[•●○◦▪▸►]\s*', multiLine: true),
      (match) {
        final indent = match.group(1) ?? '';
        return '$indent- ';
      },
    );

    return result;
  }

  /// Remove Claude's thinking tags
  String _cleanThinkingTags(String content) {
    // Remove <thinking>...</thinking> blocks (Claude internal reasoning)
    String result = content.replaceAll(
      RegExp(r'<thinking>[\s\S]*?</thinking>', caseSensitive: false),
      '',
    );

    // Remove <antThinking>...</antThinking> blocks
    result = result.replaceAll(
      RegExp(r'<antThinking>[\s\S]*?</antThinking>', caseSensitive: false),
      '',
    );

    // Clean up any resulting double newlines
    result = result.replaceAll(RegExp(r'\n{3,}'), '\n\n');

    return result.trim();
  }

  /// Check if content needs normalization
  bool needsNormalization(String content) {
    return _latexNormalizer.needsNormalization(content) ||
        _codeBlockNormalizer.needsNormalization(content) ||
        content.contains('<thinking>') ||
        content.contains('•') ||
        content.contains('●');
  }
}
