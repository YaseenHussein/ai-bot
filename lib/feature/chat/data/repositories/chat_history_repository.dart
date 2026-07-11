import 'package:chat_bot_ai/feature/chat/data/models/chat_session_model.dart';

abstract class ChatHistoryRepository {
  /// تهيئة المستودع والتأكد من جاهزية التخزين
  Future<void> init();

  /// استرجاع كل الجلسات المخزنة محلياً
  List<ChatSession> getSessions();

  /// حفظ كل الجلسات محلياً
  Future<void> saveSessions(List<ChatSession> sessions);

  /// مسح جميع البيانات المخزنة
  Future<void> clearAll();
}
