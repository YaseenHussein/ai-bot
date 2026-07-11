import 'package:hive_ce/hive.dart';
import 'package:chat_bot_ai/feature/chat/data/models/chat_session_model.dart';
import 'package:chat_bot_ai/feature/chat/data/repositories/chat_history_repository.dart';

class ChatHistoryRepositoryImpl implements ChatHistoryRepository {
  static const String _boxName = 'chat_sessions_box';

  @override
  Future<void> init() async {
    if (!Hive.isBoxOpen(_boxName)) {
      await Hive.openBox(_boxName);
    }
  }

  @override
  List<ChatSession> getSessions() {
    try {
      final box = Hive.box(_boxName);
      final rawSessions = box.get('sessions', defaultValue: []) as List<dynamic>;

      final sessions = rawSessions
          .map((s) => ChatSession.fromJson(Map<String, dynamic>.from(s as Map)))
          .toList();

      // ترتيب الجلسات بحيث تظهر الأحدث في الأعلى دائماً
      sessions.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return sessions;
    } catch (_) {
      return [];
    }
  }

  @override
  Future<void> saveSessions(List<ChatSession> sessions) async {
    try {
      final box = Hive.box(_boxName);
      final rawList = sessions.map((s) => s.toJson()).toList();
      await box.put('sessions', rawList);
    } catch (_) {
      // التعامل مع الأخطاء محلياً أو إرسالها للطبقات الأعلى
    }
  }

  @override
  Future<void> clearAll() async {
    try {
      final box = Hive.box(_boxName);
      await box.clear();
    } catch (_) {}
  }
}
