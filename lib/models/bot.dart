// Default location: lib/models/bot.dart
// Bot model to represent different AI assistant configurations

const _unset = Object();

class Bot {
  final String id;
  final String name;
  final String model; // OpenAI/OpenRouter model identifier (e.g., gpt-4o, anthropic/claude-3)
  final String? description;
  final String? systemPrompt;
  final double? temperature;
  final int? maxTokens;
  final String? iconName;
  final double? promptPrice; // USD per token
  final double? completionPrice; // USD per token

  const Bot({
    required this.id,
    required this.name,
    required this.model,
    this.description,
    this.systemPrompt,
    this.temperature,
    this.maxTokens,
    this.iconName,
    this.promptPrice,
    this.completionPrice,
  });

  /// Whether this model is free to use (both prompt and completion price are 0)
  bool get isFree =>
      (promptPrice != null || completionPrice != null) &&
      (promptPrice ?? 0) == 0 &&
      (completionPrice ?? 0) == 0;

  /// Formatted pricing per 1M tokens (e.g. "$2.50 / $10.00 per 1M tkn" or "Free")
  String get formattedPricing {
    if (promptPrice == null && completionPrice == null) return '';
    if (isFree) return 'Free';
    final promptPerM = (promptPrice ?? 0) * 1000000;
    final completionPerM = (completionPrice ?? 0) * 1000000;
    return '\$${promptPerM.toStringAsFixed(2)} / \$${completionPerM.toStringAsFixed(2)} per 1M tkn';
  }

  // Convert Bot instance to JSON map
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'model': model,
      'description': description,
      'systemPrompt': systemPrompt,
      'temperature': temperature,
      'maxTokens': maxTokens,
      'iconName': iconName,
      'promptPrice': promptPrice,
      'completionPrice': completionPrice,
    };
  }

  // Create Bot instance from JSON map
  factory Bot.fromJson(Map<String, dynamic> json) {
    return Bot(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      model: (json['model'] ?? '').toString(),
      description: json['description'] as String?,
      systemPrompt: json['systemPrompt'] as String?,
      temperature: (json['temperature'] as num?)?.toDouble(),
      maxTokens: (json['maxTokens'] as num?)?.toInt(),
      iconName: json['iconName'] as String?,
      promptPrice: (json['promptPrice'] as num?)?.toDouble(),
      completionPrice: (json['completionPrice'] as num?)?.toDouble(),
    );
  }

  // Create a copy of Bot with updated fields (supports clearing nullable fields via null)
  Bot copyWith({
    String? id,
    String? name,
    String? model,
    Object? description = _unset,
    Object? systemPrompt = _unset,
    Object? temperature = _unset,
    Object? maxTokens = _unset,
    Object? iconName = _unset,
    Object? promptPrice = _unset,
    Object? completionPrice = _unset,
  }) {
    return Bot(
      id: id ?? this.id,
      name: name ?? this.name,
      model: model ?? this.model,
      description: identical(description, _unset)
          ? this.description
          : description as String?,
      systemPrompt: identical(systemPrompt, _unset)
          ? this.systemPrompt
          : systemPrompt as String?,
      temperature: identical(temperature, _unset)
          ? this.temperature
          : temperature as double?,
      maxTokens:
          identical(maxTokens, _unset) ? this.maxTokens : maxTokens as int?,
      iconName:
          identical(iconName, _unset) ? this.iconName : iconName as String?,
      promptPrice: identical(promptPrice, _unset)
          ? this.promptPrice
          : promptPrice as double?,
      completionPrice: identical(completionPrice, _unset)
          ? this.completionPrice
          : completionPrice as double?,
    );
  }
}
