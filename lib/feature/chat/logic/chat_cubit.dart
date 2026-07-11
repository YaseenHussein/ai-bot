import 'dart:collection';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:chat_bot_ai/feature/chat/data/models/chat_session_model.dart';
import 'package:chat_bot_ai/feature/chat/data/repositories/chat_repository.dart';
import 'package:chat_bot_ai/feature/chat/data/repositories/chat_history_repository.dart';
import 'package:chat_bot_ai/feature/chat/logic/chat_state.dart';

class ChatCubit extends Cubit<ChatState> {
  final ChatRepository _chatRepository;
  final ChatHistoryRepository _chatHistoryRepository;

  /// طابور لإدخال الرسائل البرمجية المتتالية ومعالجتها بالتتابع
  final Queue<String> _inputQueue = Queue<String>();
  bool _isProcessingQueue = false;

  ChatCubit({
    required this._chatRepository,
    required this._chatHistoryRepository,
  }) : super(const ChatState()) {
    _loadSessions();
  }

  /// 1. تحميل الجلسات من المستودع المحلي
  void _loadSessions() {
    final sessions = _chatHistoryRepository.getSessions();
    if (sessions.isEmpty) {
      _createNewSessionLocally(sessions);
    } else {
      emit(state.copyWith(
        sessions: sessions,
        currentSessionId: sessions.first.id,
      ));
    }
  }

  /// 2. إنشاء محادثة جديدة
  void createNewSession() {
    final currentSession = state.currentSession;
    if (currentSession != null && currentSession.messages.isEmpty) {
      return;
    }
    final updatedSessions = List<ChatSession>.from(state.sessions);
    _createNewSessionLocally(updatedSessions);
  }

  void _createNewSessionLocally(List<ChatSession> currentSessions) {
    final newId = DateTime.now().millisecondsSinceEpoch.toString();
    final newSession = ChatSession(
      id: newId,
      title: 'محادثة جديدة',
      messages: const [],
      createdAt: DateTime.now(),
    );

    currentSessions.insert(0, newSession);

    emit(state.copyWith(
      sessions: currentSessions,
      currentSessionId: newId,
    ));
    _chatHistoryRepository.saveSessions(state.sessions);
  }

  /// 3. التنقل بين المحادثات
  void selectSession(String sessionId) {
    emit(state.copyWith(currentSessionId: sessionId));
  }

  /// 4. حذف محادثة
  void deleteSession(String sessionId) {
    final updatedSessions =
        state.sessions.where((s) => s.id != sessionId).toList();

    String? nextSessionId = state.currentSessionId;
    if (state.currentSessionId == sessionId) {
      nextSessionId = updatedSessions.isNotEmpty ? updatedSessions.first.id : null;
    }

    emit(state.copyWith(
      sessions: updatedSessions,
      currentSessionId: nextSessionId,
    ));

    if (updatedSessions.isEmpty) {
      _createNewSessionLocally([]);
    } else {
      _chatHistoryRepository.saveSessions(state.sessions);
    }
  }

  /// 5. إرسال الرسالة وإضافتها للطابور مع العنونة الذكية حسب الرسالة الأولى
  Future<void> sendMessage(String input) async {
    final text = input.trim();
    if (text.isEmpty) return;

    final currentSession = state.currentSession;
    if (currentSession == null) return;

    final updatedMessages = List<ChatMessageEntity>.from(currentSession.messages);
    updatedMessages.add(ChatMessageEntity(text: text, isUser: true, status: MessageStatus.sending));

    // توليد عنوان ذكي للمحادثة يعتمد على أول رسالة يرسلها المستخدم
    String title = currentSession.title;
    if (currentSession.messages.isEmpty) {
      title = text.length > 25 ? '${text.substring(0, 22)}...' : text;
    }

    final updatedSession = currentSession.copyWith(
      messages: updatedMessages,
      title: title,
    );

    final updatedSessions = state.sessions.map((s) {
      return s.id == currentSession.id ? updatedSession : s;
    }).toList();

    emit(state.copyWith(
      sessions: updatedSessions,
      isLoading: true,
      queueLength: state.queueLength + 1,
    ));
    _chatHistoryRepository.saveSessions(state.sessions);

    // إضافة النص للطابور لمعالجته تسلسلياً
    _inputQueue.addLast(text);
    _processQueue();
  }

  /// 6. معالجة الطابور تسلسلياً لضمان حفظ السياق (previous_interaction_id)
  Future<void> _processQueue() async {
    if (_isProcessingQueue) return;
    _isProcessingQueue = true;

    while (_inputQueue.isNotEmpty) {
      final currentInput = _inputQueue.first;
      final currentSession = state.currentSession;

      if (currentSession == null) {
        _inputQueue.removeFirst();
        emit(state.copyWith(queueLength: _inputQueue.length));
        continue;
      }

      try {
        final response = await _chatRepository.sendMessage(
          currentInput,
          previousInteractionId: currentSession.previousInteractionId,
        );

        final freshSession = state.sessions.firstWhere((s) => s.id == currentSession.id);
        final freshMessages = List<ChatMessageEntity>.from(freshSession.messages);

        // تحديث حالة الرسالة المرسلة بنجاح إلى تم الإرسال
        final msgIndex = freshMessages.indexWhere(
          (m) => m.isUser && m.text == currentInput && m.status == MessageStatus.sending,
        );
        if (msgIndex != -1) {
          freshMessages[msgIndex] = freshMessages[msgIndex].copyWith(status: MessageStatus.sent);
        }

        freshMessages.add(
          ChatMessageEntity(
            text: response.responseText,
            isUser: false,
            repliedToText: currentInput,
          ),
        );

        final updatedSession = freshSession.copyWith(
          messages: freshMessages,
          previousInteractionId: response.id,
        );

        final updatedSessions = state.sessions.map((s) {
          return s.id == freshSession.id ? updatedSession : s;
        }).toList();

        _inputQueue.removeFirst();

        emit(state.copyWith(
          sessions: updatedSessions,
          isLoading: _inputQueue.isNotEmpty,
          queueLength: _inputQueue.length,
        ));
        _chatHistoryRepository.saveSessions(state.sessions);
      } catch (e) {
        _inputQueue.removeFirst();

        final freshSession = state.sessions.firstWhere((s) => s.id == currentSession.id);
        final freshMessages = List<ChatMessageEntity>.from(freshSession.messages);

        // تحديث حالة الرسالة التي فشل إرسالها إلى فشل
        final msgIndex = freshMessages.indexWhere(
          (m) => m.isUser && m.text == currentInput && m.status == MessageStatus.sending,
        );
        if (msgIndex != -1) {
          freshMessages[msgIndex] = freshMessages[msgIndex].copyWith(status: MessageStatus.failed);
        } else {
          // حل احتياطي في حال عدم إيجاد الرسالة بالبحث
          final lastUserIndex = freshMessages.lastIndexWhere((m) => m.isUser);
          if (lastUserIndex != -1) {
            freshMessages[lastUserIndex] = freshMessages[lastUserIndex].copyWith(status: MessageStatus.failed);
          }
        }

        final updatedSession = freshSession.copyWith(messages: freshMessages);
        final updatedSessions = state.sessions.map((s) {
          return s.id == freshSession.id ? updatedSession : s;
        }).toList();

        emit(state.copyWith(
          sessions: updatedSessions,
          isLoading: _inputQueue.isNotEmpty,
          queueLength: _inputQueue.length,
          errorMessage: e.toString().replaceFirst('Exception: ', ''),
        ));
        _chatHistoryRepository.saveSessions(state.sessions);
      }
    }

    _isProcessingQueue = false;
    emit(state.copyWith(isLoading: false));
  }

  /// 7. إعادة محاولة إرسال رسالة فشل إرسالها سابقاً
  Future<void> resendMessage(int index) async {
    final currentSession = state.currentSession;
    if (currentSession == null) return;

    final messages = List<ChatMessageEntity>.from(currentSession.messages);
    if (index < 0 || index >= messages.length) return;

    final failedMessage = messages[index];
    if (!failedMessage.isUser || failedMessage.status != MessageStatus.failed) return;

    // تغيير حالة الرسالة من فشل إلى جاري الإرسال
    messages[index] = failedMessage.copyWith(status: MessageStatus.sending);

    final updatedSession = currentSession.copyWith(messages: messages);
    final updatedSessions = state.sessions.map((s) {
      return s.id == currentSession.id ? updatedSession : s;
    }).toList();

    emit(state.copyWith(
      sessions: updatedSessions,
      isLoading: true,
      queueLength: state.queueLength + 1,
    ));
    _chatHistoryRepository.saveSessions(state.sessions);

    // إضافة الرسالة إلى الطابور ومعالجتها مجدداً
    _inputQueue.addLast(failedMessage.text);
    _processQueue();
  }

  /// مسح محتويات المحادثة النشطة حالياً وإرجاعها للصفر
  void clearChat() {
    final currentSession = state.currentSession;
    if (currentSession == null) return;

    final updatedSession = currentSession.copyWith(
      messages: const [],
      title: 'محادثة فارغة',
      previousInteractionId: null,
    );

    final updatedSessions = state.sessions.map((s) {
      return s.id == currentSession.id ? updatedSession : s;
    }).toList();

    emit(state.copyWith(
      sessions: updatedSessions,
      isLoading: false,
    ));
    _chatHistoryRepository.saveSessions(state.sessions);
  }

  /// حذف رسالة محددة بالترتيب (index) من المحادثة النشطة حالياً
  void deleteMessage(int index) {
    final currentSession = state.currentSession;
    if (currentSession == null) return;

    final updatedMessages = List<ChatMessageEntity>.from(currentSession.messages);
    if (index >= 0 && index < updatedMessages.length) {
      updatedMessages.removeAt(index);
    }

    final updatedSession = currentSession.copyWith(
      messages: updatedMessages,
    );

    final updatedSessions = state.sessions.map((s) {
      return s.id == currentSession.id ? updatedSession : s;
    }).toList();

    emit(state.copyWith(
      sessions: updatedSessions,
    ));
    _chatHistoryRepository.saveSessions(state.sessions);
  }

  /// مسح جميع الجلسات نهائياً
  Future<void> clearAllSessions() async {
    _inputQueue.clear();
    _isProcessingQueue = false;
    emit(const ChatState());
    await _chatHistoryRepository.clearAll();
    _createNewSessionLocally([]);
  }
}
