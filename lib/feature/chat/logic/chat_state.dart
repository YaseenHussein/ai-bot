import 'package:equatable/equatable.dart';
import 'package:chat_bot_ai/feature/chat/data/models/chat_session_model.dart';

class ChatState extends Equatable {
  final List<ChatSession> sessions;
  final String? currentSessionId;
  final bool isLoading;
  final String? errorMessage;
  final int queueLength;

  const ChatState({
    this.sessions = const [],
    this.currentSessionId,
    this.isLoading = false,
    this.errorMessage,
    this.queueLength = 0,
  });

  /// الحصول على الجلسة الحالية النشطة
  ChatSession? get currentSession {
    if (currentSessionId == null || sessions.isEmpty) return null;
    return sessions.firstWhere(
      (s) => s.id == currentSessionId,
      orElse: () => sessions.first,
    );
  }

  /// الحصول على رسائل الجلسة الحالية النشطة
  List<ChatMessageEntity> get currentMessages => currentSession?.messages ?? const [];

  ChatState copyWith({
    List<ChatSession>? sessions,
    String? currentSessionId,
    bool? isLoading,
    String? errorMessage,
    int? queueLength,
  }) {
    return ChatState(
      sessions: sessions ?? this.sessions,
      currentSessionId: currentSessionId ?? this.currentSessionId,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage, // يصفر الخطأ عند عدم تمريره
      queueLength: queueLength ?? this.queueLength,
    );
  }

  @override
  List<Object?> get props => [
        sessions,
        currentSessionId,
        isLoading,
        errorMessage,
        queueLength,
      ];
}
