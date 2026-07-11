import 'package:equatable/equatable.dart';

enum MessageStatus { sending, sent, failed }

class ChatMessageEntity extends Equatable {
  final String text;
  final bool isUser;
  final DateTime timestamp;
  final String? repliedToText;
  final MessageStatus status;

  ChatMessageEntity({
    required this.text,
    required this.isUser,
    DateTime? timestamp,
    this.repliedToText,
    this.status = MessageStatus.sent,
  }) : timestamp = timestamp ?? DateTime.now();

  ChatMessageEntity copyWith({
    String? text,
    bool? isUser,
    DateTime? timestamp,
    String? repliedToText,
    MessageStatus? status,
  }) {
    return ChatMessageEntity(
      text: text ?? this.text,
      isUser: isUser ?? this.isUser,
      timestamp: timestamp ?? this.timestamp,
      repliedToText: repliedToText ?? this.repliedToText,
      status: status ?? this.status,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'text': text,
      'isUser': isUser,
      'timestamp': timestamp.toIso8601String(),
      'repliedToText': repliedToText,
      'status': status.name,
    };
  }

  factory ChatMessageEntity.fromJson(Map<String, dynamic> json) {
    return ChatMessageEntity(
      text: json['text'] as String? ?? '',
      isUser: json['isUser'] as bool? ?? true,
      timestamp: json['timestamp'] != null
          ? DateTime.tryParse(json['timestamp'] as String)
          : null,
      repliedToText: json['repliedToText'] as String?,
      status: json['status'] != null
          ? MessageStatus.values.firstWhere(
              (e) => e.name == json['status'],
              orElse: () => MessageStatus.sent,
            )
          : MessageStatus.sent,
    );
  }

  @override
  List<Object?> get props => [text, isUser, timestamp, repliedToText, status];
}

class ChatSession extends Equatable {
  final String id;
  final String title;
  final List<ChatMessageEntity> messages;
  final String? previousInteractionId;
  final DateTime createdAt;

  const ChatSession({
    required this.id,
    required this.title,
    required this.messages,
    this.previousInteractionId,
    required this.createdAt,
  });

  ChatSession copyWith({
    String? title,
    List<ChatMessageEntity>? messages,
    String? previousInteractionId,
  }) {
    return ChatSession(
      id: id,
      title: title ?? this.title,
      messages: messages ?? this.messages,
      previousInteractionId:
          previousInteractionId ?? this.previousInteractionId,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'messages': messages.map((m) => m.toJson()).toList(),
      'previousInteractionId': previousInteractionId,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory ChatSession.fromJson(Map<String, dynamic> json) {
    final messagesRaw = json['messages'] as List<dynamic>? ?? [];
    final messages = messagesRaw
        .map((m) => ChatMessageEntity.fromJson(Map<String, dynamic>.from(m as Map)))
        .toList();

    return ChatSession(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? 'محادثة جديدة',
      messages: messages,
      previousInteractionId: json['previousInteractionId'] as String?,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'] as String) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  @override
  List<Object?> get props => [id, title, messages, previousInteractionId, createdAt];
}
