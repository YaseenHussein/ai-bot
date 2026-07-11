import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:chat_bot_ai/feature/chat/logic/chat_cubit.dart';
import 'package:chat_bot_ai/feature/chat/logic/chat_state.dart';
import 'package:chat_bot_ai/feature/chat/presentation/widgets/chat_input_field.dart';
import 'package:chat_bot_ai/feature/chat/presentation/widgets/chat_message_bubble.dart';
import 'package:chat_bot_ai/feature/chat/data/models/chat_session_model.dart';

class ChatView extends StatefulWidget {
  const ChatView({super.key});

  @override
  State<ChatView> createState() => _ChatViewState();
}

class _ChatViewState extends State<ChatView> {
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  String _getSessionTitle(ChatSession session) {
    if (session.title == 'محادثة جديدة') {
      return 'new_chat_title'.tr();
    } else if (session.title == 'محادثة فارغة') {
      return 'empty_chat_title'.tr();
    }
    return session.title;
  }

  String _getMessagesCountText(int count) {
    if (count == 0) return '';
    if (count == 1) return 'one_message_count'.tr();
    if (count == 2) return 'two_messages_count'.tr();
    return 'messages_count'.tr(args: [count.toString()]);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return BlocConsumer<ChatCubit, ChatState>(
      listener: (context, state) {
        _scrollToBottom();
        if (state.errorMessage != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.errorMessage!),
              backgroundColor: colorScheme.error,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      },
      builder: (context, state) {
        final currentSession = state.currentSession;
        final messages = state.currentMessages;

        return Scaffold(
          appBar: AppBar(
            title: Row(
              children: [
                const CircleAvatar(
                  radius: 18,
                  child: Icon(Icons.smart_toy_rounded, size: 20),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        currentSession != null
                            ? _getSessionTitle(currentSession)
                            : 'app_title'.tr(),
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        'role_title'.tr(),
                        style: const TextStyle(fontSize: 10),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.refresh_rounded),
                tooltip: 'clear_current_chat'.tr(),
                onPressed: () => _showClearChatDialog(context),
              ),
            ],
          ),
          // الدرج الجانبي لسجل المحادثات
          drawer: Drawer(
            child: SafeArea(
              child: Column(
                children: [
                  // رأس الدرج الجانبي
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'chat_history'.tr(),
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.add_comment_rounded),
                          tooltip: 'new_chat'.tr(),
                          color: colorScheme.primary,
                          onPressed: () {
                            context.read<ChatCubit>().createNewSession();
                            Navigator.pop(context); // إغلاق الـ Drawer
                          },
                        ),
                      ],
                    ),
                  ),
                  const Divider(),
                  // قائمة المحادثات
                  Expanded(
                    child: ListView.builder(
                      itemCount: state.sessions.length,
                      itemBuilder: (context, index) {
                        final session = state.sessions[index];
                        final isSelected = session.id == state.currentSessionId;

                        return ListTile(
                          selected: isSelected,
                          selectedColor: colorScheme.primary,
                          selectedTileColor: colorScheme.primaryContainer
                              .withValues(alpha: 0.3),
                          leading: const Icon(
                            Icons.chat_bubble_outline_rounded,
                          ),
                          title: Text(
                            _getSessionTitle(session),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 14),
                          ),
                          subtitle: Text(
                            _getMessagesCountText(session.messages.length),
                            style: const TextStyle(fontSize: 11),
                          ),
                          trailing: IconButton(
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              size: 20,
                            ),
                            color: colorScheme.error.withValues(alpha: 0.7),
                            onPressed: () {
                              _showDeleteSessionDialog(context, session.id);
                            },
                          ),
                          onTap: () {
                            context.read<ChatCubit>().selectSession(session.id);
                            Navigator.pop(context);
                          },
                        );
                      },
                    ),
                  ),
                  const Divider(),
                  // زر تغيير اللغة
                  ListTile(
                    leading: const Icon(Icons.language_rounded),
                    title: Text('change_language'.tr()),
                    subtitle: Text(
                      context.locale.languageCode == 'ar'
                          ? 'العربية'
                          : 'English',
                    ),
                    onTap: () {
                      final newLocale = context.locale.languageCode == 'ar'
                          ? const Locale('en')
                          : const Locale('ar');
                      context.setLocale(newLocale);
                    },
                  ),
                  // حذف كل السجل
                  ListTile(
                    leading: Icon(
                      Icons.delete_forever_rounded,
                      color: colorScheme.error,
                    ),
                    title: Text(
                      'clear_history'.tr(),
                      style: TextStyle(color: colorScheme.error, fontSize: 14),
                    ),
                    onTap: () {
                      showDialog(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: Text('clear_history_confirm_title'.tr()),
                          content: Text('clear_history_confirm_body'.tr()),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx),
                              child: Text('cancel'.tr()),
                            ),
                            TextButton(
                              onPressed: () {
                                context.read<ChatCubit>().clearAllSessions();
                                Navigator.pop(ctx);
                                Navigator.pop(context);
                              },
                              style: TextButton.styleFrom(
                                foregroundColor: colorScheme.error,
                              ),
                              child: Text('delete_all'.tr()),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
          body: Column(
            children: [
              Expanded(
                child: messages.isEmpty
                    ? _buildEmptyState(colorScheme)
                    : ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        itemCount: messages.length + (state.isLoading ? 1 : 0),
                        itemBuilder: (context, index) {
                          if (state.isLoading && index == messages.length) {
                            return _buildTypingIndicator(context, colorScheme);
                          }
                          return ChatMessageBubble(
                            message: messages[index],
                            onDelete: () =>
                                _showDeleteMessageDialog(context, index),
                            onRetry: () =>
                                context.read<ChatCubit>().resendMessage(index),
                          );
                        },
                      ),
              ),
              ChatInputField(
                queueLength: state.queueLength,
                isLoading: state.isLoading,
                onSend: (text) => context.read<ChatCubit>().sendMessage(text),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildEmptyState(ColorScheme colorScheme) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.chat_bubble_outline_rounded,
            size: 72,
            color: colorScheme.outline.withValues(alpha: 0.5),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Text(
              'empty_state_text'.tr(),
              style: TextStyle(fontSize: 15, color: colorScheme.outline),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTypingIndicator(BuildContext context, ColorScheme colorScheme) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerHighest,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(18),
              topRight: Radius.circular(18),
              bottomRight: Radius.circular(18),
              bottomLeft: Radius.circular(4),
            ),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _DotAnimation(delay: 0),
              SizedBox(width: 4),
              _DotAnimation(delay: 200),
              SizedBox(width: 4),
              _DotAnimation(delay: 400),
            ],
          ),
        ),
      ),
    );
  }

  void _showDeleteMessageDialog(BuildContext context, int index) {
    final colorScheme = Theme.of(context).colorScheme;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('delete_msg_title'.tr()),
        content: Text('delete_msg_body'.tr()),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('cancel'.tr()),
          ),
          TextButton(
            onPressed: () {
              context.read<ChatCubit>().deleteMessage(index);
              Navigator.pop(ctx);
            },
            style: TextButton.styleFrom(foregroundColor: colorScheme.error),
            child: Text('delete'.tr()),
          ),
        ],
      ),
    );
  }

  void _showClearChatDialog(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('clear_chat_title'.tr()),
        content: Text('clear_chat_body'.tr()),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('cancel'.tr()),
          ),
          TextButton(
            onPressed: () {
              context.read<ChatCubit>().clearChat();
              Navigator.pop(ctx);
            },
            style: TextButton.styleFrom(foregroundColor: colorScheme.error),
            child: Text('delete'.tr()),
          ),
        ],
      ),
    );
  }

  void _showDeleteSessionDialog(BuildContext context, String sessionId) {
    final colorScheme = Theme.of(context).colorScheme;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('delete_session_title'.tr()),
        content: Text('delete_session_body'.tr()),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('cancel'.tr()),
          ),
          TextButton(
            onPressed: () {
              context.read<ChatCubit>().deleteSession(sessionId);
              Navigator.pop(ctx);
            },
            style: TextButton.styleFrom(foregroundColor: colorScheme.error),
            child: Text('delete'.tr()),
          ),
        ],
      ),
    );
  }
}

class _DotAnimation extends StatefulWidget {
  final int delay;
  const _DotAnimation({required this.delay});

  @override
  State<_DotAnimation> createState() => _DotAnimationState();
}

class _DotAnimationState extends State<_DotAnimation>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _animation = Tween<double>(
      begin: 0,
      end: -6,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
    Future.delayed(Duration(milliseconds: widget.delay), () {
      if (mounted) _controller.repeat(reverse: true);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (_, _) => Transform.translate(
        offset: Offset(0, _animation.value),
        child: CircleAvatar(
          radius: 4,
          backgroundColor: Theme.of(context).colorScheme.outline,
        ),
      ),
    );
  }
}
