import 'package:chat_bot_ai/feature/chat/data/models/chat_response_model.dart';

/// العقد (Contract) الذي تلتزم به أي تنفيذ للمستودع
abstract class ChatRepository {
  /// يرسل رسالة المستخدم إلى الـ API.
  ///
  /// [input] نص الرسالة من المستخدم.
  /// [previousInteractionId] معرّف التفاعل السابق للحفاظ على السياق،
  /// يكون null في أول طلب.
  Future<ChatResponseModel> sendMessage(
    String input, {
    String? previousInteractionId,
  });
}
