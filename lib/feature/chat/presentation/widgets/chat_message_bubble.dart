import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:chat_bot_ai/feature/chat/data/models/chat_session_model.dart';
import 'package:chat_bot_ai/feature/chat/presentation/widgets/code_block_builder.dart';

class ChatMessageBubble extends StatelessWidget {
  final ChatMessageEntity message;
  final VoidCallback? onDelete;
  final VoidCallback? onRetry;

  const ChatMessageBubble({
    super.key,
    required this.message,
    this.onDelete,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final isUser = message.isUser;
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
      child: Column(
        crossAxisAlignment: isUser
            ? CrossAxisAlignment.end
            : CrossAxisAlignment.start,
        children: [
          Align(
            alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (isUser && message.status == MessageStatus.failed) ...[
                  IconButton(
                    onPressed: onRetry,
                    icon: Icon(
                      Icons.refresh_rounded,
                      color: colorScheme.error,
                    ),
                    tooltip: 'resend_tooltip'.tr(),
                  ),
                  const SizedBox(width: 4),
                ],
                GestureDetector(
                  onLongPress: onDelete,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.of(context).size.width * 0.75,
                    ),
                    child: Opacity(
                      opacity: message.status == MessageStatus.sending ? 0.6 : 1.0,
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: isUser ? 10 : 8,
                        ),
                        decoration: BoxDecoration(
                          color: isUser
                              ? (message.status == MessageStatus.failed
                                  ? colorScheme.errorContainer
                                  : colorScheme.primary)
                              : colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.only(
                            topLeft: const Radius.circular(18),
                            topRight: const Radius.circular(18),
                            bottomLeft: Radius.circular(isUser ? 18 : 4),
                            bottomRight: Radius.circular(isUser ? 4 : 18),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.05),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (!isUser &&
                                message.repliedToText != null &&
                                message.repliedToText!.isNotEmpty) ...[
                              _buildReplyQuote(
                                context,
                                message.repliedToText!,
                                colorScheme,
                              ),
                              const SizedBox(height: 8),
                            ],
                            isUser
                                ? MarkdownBody(
                                    data: _linkifyText(message.text),
                                    selectable: false,
                                    onTapLink: (text, href, title) =>
                                        _handleLinkTap(context, href),
                                    styleSheet: _buildUserMarkdownStyle(
                                      context,
                                      colorScheme,
                                      isFailed: message.status == MessageStatus.failed,
                                    ),
                                  )
                                : MarkdownBody(
                                    data: _linkifyText(message.text),
                                    selectable: false,
                                    builders: {'pre': CodeBlockBuilder(context)},
                                    onTapLink: (text, href, title) =>
                                        _handleLinkTap(context, href),
                                    styleSheet: _buildMarkdownStyle(
                                      context,
                                      colorScheme,
                                    ),
                                  ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (isUser && message.status == MessageStatus.failed)
            Padding(
              padding: const EdgeInsets.only(top: 4, right: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.error_outline_rounded,
                    size: 13,
                    color: colorScheme.error,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'send_failed'.tr(),
                    style: TextStyle(
                      fontSize: 11,
                      color: colorScheme.error,
                    ),
                  ),
                ],
              ),
            ),
          if (isUser && message.status == MessageStatus.sending)
            Padding(
              padding: const EdgeInsets.only(top: 4, right: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 10,
                    height: 10,
                    child: CircularProgressIndicator(
                      strokeWidth: 1.5,
                      color: colorScheme.outline,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'sending'.tr(),
                    style: TextStyle(
                      fontSize: 10,
                      color: colorScheme.outline,
                    ),
                  ),
                ],
              ),
            ),
          // زر نسخ النص بالكامل للبوت
          if (!isUser)
            Padding(
              padding: const EdgeInsets.only(left: 8, top: 4),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () {
                  Clipboard.setData(ClipboardData(text: message.text));
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('message_copied'.tr()),
                      duration: const Duration(seconds: 1),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.copy_rounded,
                        size: 13,
                        color: colorScheme.outline,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'copy_message'.tr(),
                        style: TextStyle(
                          fontSize: 11,
                          color: colorScheme.outline,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildReplyQuote(
    BuildContext context,
    String text,
    ColorScheme colorScheme,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          children: [
            Container(width: 4, color: colorScheme.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                child: Row(
                  children: [
                    Icon(
                      Icons.reply_rounded,
                      size: 16,
                      color: colorScheme.primary,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        text,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  MarkdownStyleSheet _buildMarkdownStyle(
    BuildContext context,
    ColorScheme colorScheme,
  ) {
    final textTheme = Theme.of(context).textTheme;
    final baseColor = colorScheme.onSurfaceVariant;

    return MarkdownStyleSheet(
      p: textTheme.bodyMedium?.copyWith(
        color: baseColor,
        fontSize: 15,
        height: 1.5,
      ),
      h1: textTheme.titleLarge?.copyWith(
        color: baseColor,
        fontWeight: FontWeight.bold,
      ),
      h2: textTheme.titleMedium?.copyWith(
        color: baseColor,
        fontWeight: FontWeight.bold,
      ),
      h3: textTheme.titleSmall?.copyWith(
        color: baseColor,
        fontWeight: FontWeight.w600,
      ),
      code: textTheme.bodySmall?.copyWith(
        fontFamily: 'monospace',
        color: colorScheme.primary,
        backgroundColor: colorScheme.primaryContainer.withValues(alpha: 0.4),
      ),
      blockquoteDecoration: BoxDecoration(
        border: Border(left: BorderSide(color: colorScheme.primary, width: 3)),
        color: colorScheme.primaryContainer.withValues(alpha: 0.2),
      ),
      blockquotePadding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 4,
      ),
      listBullet: textTheme.bodyMedium?.copyWith(color: colorScheme.primary),
      horizontalRuleDecoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: colorScheme.outlineVariant, width: 1),
        ),
      ),
      tableHead: textTheme.bodySmall?.copyWith(
        fontWeight: FontWeight.bold,
        color: baseColor,
      ),
      tableBody: textTheme.bodySmall?.copyWith(color: baseColor),
      tableBorder: TableBorder.all(color: colorScheme.outlineVariant, width: 1),
      tableHeadAlign: TextAlign.center,
      tableCellsPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      strong: TextStyle(color: baseColor, fontWeight: FontWeight.bold),
      em: TextStyle(color: baseColor, fontStyle: FontStyle.italic),
      a: TextStyle(
        color: colorScheme.primary,
        decoration: TextDecoration.underline,
        decorationColor: colorScheme.primary,
      ),
    );
  }

  MarkdownStyleSheet _buildUserMarkdownStyle(
    BuildContext context,
    ColorScheme colorScheme, {
    bool isFailed = false,
  }) {
    final textTheme = Theme.of(context).textTheme;
    final baseColor = isFailed ? colorScheme.onErrorContainer : colorScheme.onPrimary;

    return MarkdownStyleSheet(
      p: textTheme.bodyMedium?.copyWith(
        color: baseColor,
        fontSize: 15,
        height: 1.4,
      ),
      a: TextStyle(
        color: baseColor,
        decoration: TextDecoration.underline,
        decorationColor: baseColor,
        fontWeight: FontWeight.bold,
      ),
    );
  }

  Future<void> _handleLinkTap(BuildContext context, String? href) async {
    if (href != null) {
      var urlString = href.trim();
      if (!urlString.startsWith(RegExp(r'[a-zA-Z]+:'))) {
        urlString = 'https://$urlString';
      }
      final uri = Uri.tryParse(urlString);
      if (uri != null) {
        try {
          final launched = await launchUrl(uri);
          if (!launched && context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('cannot_open_link'.tr(args: [urlString])),
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
        } catch (e) {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('error_opening_link'.tr(args: [e.toString()])),
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
        }
      }
    }
  }

  String _linkifyText(String text) {
    if (text.isEmpty) return text;

    final markdownLinkRegex = RegExp(r'\[[^\]]*\]\([^\)]*\)');
    final matches = markdownLinkRegex.allMatches(text);
    if (matches.isEmpty) {
      return _linkifyPlainString(text);
    }

    final StringBuffer buffer = StringBuffer();
    int lastIndex = 0;

    for (final match in matches) {
      if (match.start > lastIndex) {
        final plain = text.substring(lastIndex, match.start);
        buffer.write(_linkifyPlainString(plain));
      }
      buffer.write(match.group(0));
      lastIndex = match.end;
    }

    if (lastIndex < text.length) {
      final plain = text.substring(lastIndex);
      buffer.write(_linkifyPlainString(plain));
    }

    return buffer.toString();
  }

  String _linkifyPlainString(String text) {
    // Alternation: match URL or match Phone
    // Group 1: URL
    // Group 2: Phone
    final combinedRegex = RegExp(
      r'(https?://[^\s<]+|www\.[^\s<]+|wa\.me/[0-9\+]+)|((?:\+?966|0)5\d{8})',
      caseSensitive: false,
    );

    return text.replaceAllMapped(combinedRegex, (match) {
      final urlMatch = match.group(1);
      final phoneMatch = match.group(2);

      if (urlMatch != null) {
        var href = urlMatch;
        if (href.startsWith('wa.me/')) {
          href = 'https://$href';
        } else if (href.startsWith('www.')) {
          href = 'https://$href';
        }
        return '[$urlMatch]($href)';
      } else if (phoneMatch != null) {
        var cleanNumber = phoneMatch.replaceAll(RegExp(r'\D'), '');
        if (cleanNumber.startsWith('05')) {
          cleanNumber = '966${cleanNumber.substring(1)}';
        } else if (cleanNumber.startsWith('5') && cleanNumber.length == 9) {
          cleanNumber = '966$cleanNumber';
        }
        final href = 'https://wa.me/$cleanNumber';
        return '[$phoneMatch]($href)';
      }

      return match.group(0)!;
    });
  }
}
