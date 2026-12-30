// Default location: lib/models/message.dart
// Message model to represent chat messages in the application

enum MessageRole { user, assistant, system }

const _unset = Object();

class Message {
  final String id;
  final String? sessionId;
  final String? title;
  final MessageRole role;
  final String content;
  final DateTime timestamp;
  final String? imageUrl;
  // Base64 data URI for image preview rendering (persists across restarts).
  // Optional so older stored sessions without images still deserialize cleanly.
  final String? imageBase64;
  final String? thinkingContent;
  final int? promptTokens;
  final int? completionTokens;
  final double? cost;

  const Message({
    required this.id,
    required this.role,
    required this.content,
    required this.timestamp,
    this.sessionId,
    this.title,
    this.imageUrl,
    this.imageBase64,
    this.thinkingContent,
    this.promptTokens,
    this.completionTokens,
    this.cost,
  });

  /// Total tokens used for this message
  int get totalTokens => (promptTokens ?? 0) + (completionTokens ?? 0);

  /// Whether token usage metadata is present on this message
  bool get hasTokenUsage => promptTokens != null || completionTokens != null;

  /// Formatted cost string
  String get formattedCost {
    if (cost == null || cost! <= 0) return '';
    if (cost! < 0.0001) return '<\$0.0001';
    return '\$${cost!.toStringAsFixed(4)}';
  }

  // Convert Message instance to JSON map
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'sessionId': sessionId,
      'title': title,
      'role': role.name,
      'content': content,
      'timestamp': timestamp.toIso8601String(),
      'imageUrl': imageUrl,
      'imageBase64': imageBase64,
      'thinkingContent': thinkingContent,
      'promptTokens': promptTokens,
      'completionTokens': completionTokens,
      'cost': cost,
    };
  }

  // Create Message instance from JSON map
  factory Message.fromJson(Map<String, dynamic> json) {
    final rawTimestamp = json['timestamp'];
    final DateTime parsedTimestamp;
    if (rawTimestamp is int) {
      parsedTimestamp = DateTime.fromMillisecondsSinceEpoch(rawTimestamp);
    } else if (rawTimestamp is String) {
      parsedTimestamp = DateTime.tryParse(rawTimestamp) ?? DateTime.now();
    } else {
      parsedTimestamp = DateTime.now();
    }

    final rawPromptTokens = json['promptTokens'] ?? json['prompt_tokens'];
    final rawCompletionTokens =
        json['completionTokens'] ?? json['completion_tokens'];

    return Message(
      id: (json['id'] ?? '').toString(),
      sessionId: json['sessionId'] as String?,
      title: json['title'] as String?,
      role: MessageRole.values.firstWhere(
        (e) => e.name == json['role'],
        orElse: () => MessageRole.user,
      ),
      content: (json['content'] ?? '').toString(),
      timestamp: parsedTimestamp,
      imageUrl: json['imageUrl'] as String?,
      imageBase64: json['imageBase64'] as String?,
      thinkingContent: json['thinkingContent'] as String?,
      promptTokens: (rawPromptTokens as num?)?.toInt(),
      completionTokens: (rawCompletionTokens as num?)?.toInt(),
      cost: (json['cost'] as num?)?.toDouble(),
    );
  }

  // Create a copy of Message with updated fields (supports clearing nullable fields via null)
  Message copyWith({
    String? id,
    Object? sessionId = _unset,
    Object? title = _unset,
    MessageRole? role,
    String? content,
    DateTime? timestamp,
    Object? imageUrl = _unset,
    Object? imageBase64 = _unset,
    Object? thinkingContent = _unset,
    Object? promptTokens = _unset,
    Object? completionTokens = _unset,
    Object? cost = _unset,
  }) {
    return Message(
      id: id ?? this.id,
      sessionId:
          identical(sessionId, _unset) ? this.sessionId : sessionId as String?,
      title: identical(title, _unset) ? this.title : title as String?,
      role: role ?? this.role,
      content: content ?? this.content,
      timestamp: timestamp ?? this.timestamp,
      imageUrl:
          identical(imageUrl, _unset) ? this.imageUrl : imageUrl as String?,
      imageBase64: identical(imageBase64, _unset)
          ? this.imageBase64
          : imageBase64 as String?,
      thinkingContent: identical(thinkingContent, _unset)
          ? this.thinkingContent
          : thinkingContent as String?,
      promptTokens: identical(promptTokens, _unset)
          ? this.promptTokens
          : promptTokens as int?,
      completionTokens: identical(completionTokens, _unset)
          ? this.completionTokens
          : completionTokens as int?,
      cost: identical(cost, _unset) ? this.cost : cost as double?,
    );
  }
}
