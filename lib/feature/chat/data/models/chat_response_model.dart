class ChatResponseModel {
  final String id;
  final String status;
  final String responseText;
  final String model;

  const ChatResponseModel({
    required this.id,
    required this.status,
    required this.responseText,
    required this.model,
  });

  factory ChatResponseModel.fromJson(Map<String, dynamic> json) {
    // استخراج النص من steps → model_output → content → text
    String text = '';

    final steps = json['steps'] as List<dynamic>?;
    if (steps != null) {
      for (final step in steps) {
        final stepMap = step as Map<String, dynamic>;
        if (stepMap['type'] == 'model_output') {
          final content = stepMap['content'] as List<dynamic>?;
          if (content != null) {
            for (final item in content) {
              final itemMap = item as Map<String, dynamic>;
              if (itemMap['type'] == 'text') {
                text = itemMap['text'] as String? ?? '';
                break;
              }
            }
          }
          break;
        }
      }
    }

    return ChatResponseModel(
      id: json['id'] as String? ?? '',
      status: json['status'] as String? ?? '',
      responseText: text,
      model: json['model'] as String? ?? '',
    );
  }
}
