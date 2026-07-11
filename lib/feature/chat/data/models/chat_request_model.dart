import 'package:chat_bot_ai/constance/constance.dart';

class ChatRequestModel {
  final String model;
  final String systemInstruction;
  final String input;
  final String? previousInteractionId;

  const ChatRequestModel({
    this.model = ConstanceApp.model,
    this.systemInstruction = ConstanceApp.systemInstruction,
    required this.input,
    this.previousInteractionId,
  });

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> json = {
      'model': model,
      'system_instruction': systemInstruction,
      'input': input,
    };

    if (previousInteractionId != null) {
      json['previous_interaction_id'] = previousInteractionId;
    }

    return json;
  }
}
