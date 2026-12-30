import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/state_views.dart';
import '../../data/chat_message_model.dart';
import '../providers/chat_providers.dart';
import '../widgets/chat_bubble.dart';
import '../widgets/starter_prompts.dart';
import '../widgets/typing_indicator.dart';

class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key});

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _inputController = TextEditingController();
  final _scrollController = ScrollController();

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: AppSpacing.animNormal,
        curve: Curves.easeOutCubic,
      );
    });
  }

  Future<void> _send([String? preset]) async {
    final text = (preset ?? _inputController.text).trim();
    if (text.isEmpty) return;

    if (preset == null) {
      _inputController.clear();
    }
    _scrollToBottom();
    await ref.read(chatControllerProvider.notifier).sendMessage(text);
    _scrollToBottom();
  }

  Future<void> _confirmClearChat() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Clear chat history?'),
        content: const Text(
          'This permanently deletes all saved messages in your AI Tutor conversation.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Clear Chat'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref.read(chatControllerProvider.notifier).clearChat();
    if (mounted) {
      AppSnackbar.showInfo(context, 'Chat history cleared.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final messagesAsync = ref.watch(chatMessagesStreamProvider);
    final sendState = ref.watch(chatControllerProvider);
    final aiService = ref.watch(aiServiceProvider);

    ref.listen(chatMessagesStreamProvider, (previous, next) {
      final prevLen = previous?.asData?.value.length ?? 0;
      final nextLen = next.asData?.value.length ?? 0;
      if (nextLen > prevLen) {
        _scrollToBottom();
      }
    });

    ref.listen(chatControllerProvider, (previous, next) {
      if (next.streamingText.length > (previous?.streamingText.length ?? 0)) {
        _scrollToBottom();
      }
    });

    final hasMessages = messagesAsync.asData?.value.isNotEmpty == true;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: <Widget>[
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: scheme.primary.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: scheme.primary.withValues(alpha: 0.28),
                ),
              ),
              child: Icon(
                Icons.auto_awesome_rounded,
                size: 18,
                color: scheme.primary,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Text('AI Tutor'),
                  Row(
                    children: <Widget>[
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: aiService.isConfigured
                              ? AppColors.success
                              : AppColors.warning,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          aiService.isConfigured
                              ? aiService.providerName
                              : 'Setup needed',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                            fontWeight: FontWeight.w500,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: <Widget>[
          if (hasMessages)
            IconButton(
              onPressed: sendState.isSending ? null : _confirmClearChat,
              icon: const Icon(Icons.delete_sweep_outlined),
              tooltip: 'Clear chat',
            ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints:
                const BoxConstraints(maxWidth: AppSpacing.maxChatWidth),
            child: Column(
              children: <Widget>[
                Expanded(
                  child: messagesAsync.when(
                    loading: () =>
                        const LoadingStateView(message: 'Loading chat...'),
                    error: (_, _) => ErrorStateView(
                      message: 'Could not load chat history.',
                      onRetry: () => ref.invalidate(chatMessagesStreamProvider),
                    ),
                    data: (messages) {
                      if (messages.isEmpty && !sendState.isSending) {
                        return StarterPrompts(onSelected: _send);
                      }

                      final alreadyPersisted = sendState.hasStreamingText &&
                          messages.isNotEmpty &&
                          !messages.last.isUser &&
                          messages.last.content.trim() ==
                              sendState.streamingText.trim();
                      final extraItems =
                          (sendState.isSending && !alreadyPersisted) ? 1 : 0;
                      return ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.lg,
                          AppSpacing.md,
                          AppSpacing.lg,
                          AppSpacing.md,
                        ),
                        itemCount: messages.length + extraItems,
                        itemBuilder: (context, index) {
                          if (index >= messages.length) {
                            if (sendState.hasStreamingText) {
                              return ChatBubble(
                                message: ChatMessage(
                                  id: '__streaming__',
                                  role: ChatRole.assistant,
                                  content: sendState.streamingText,
                                  createdAt: DateTime.now(),
                                ),
                                isStreaming: true,
                              );
                            }
                            return const TypingIndicator();
                          }
                          return ChatBubble(message: messages[index]);
                        },
                      );
                    },
                  ),
                ),
                if (sendState.hasError)
                  Container(
                    margin: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      0,
                      AppSpacing.lg,
                      AppSpacing.sm,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm + 2,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.error.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                      border: Border.all(
                        color: scheme.error.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Row(
                      children: <Widget>[
                        Icon(
                          Icons.error_outline_rounded,
                          color: scheme.error,
                          size: 18,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            sendState.errorMessage!,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.error,
                            ),
                          ),
                        ),
                        TextButton.icon(
                          onPressed: sendState.isSending
                              ? null
                              : () => ref
                                  .read(chatControllerProvider.notifier)
                                  .retryLast(),
                          icon: const Icon(Icons.refresh_rounded, size: 16),
                          label: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                // Modern floating pill composer
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.xs,
                    AppSpacing.lg,
                    AppSpacing.md,
                  ),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.xs,
                      AppSpacing.xs + 2,
                      AppSpacing.xs,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.surface,
                      borderRadius:
                          BorderRadius.circular(AppSpacing.radiusXl),
                      border: Border.all(color: scheme.outline),
                      boxShadow: <BoxShadow>[
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.08),
                          blurRadius: 16,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: <Widget>[
                        Expanded(
                          child: TextField(
                            controller: _inputController,
                            minLines: 1,
                            maxLines: 5,
                            textCapitalization: TextCapitalization.sentences,
                            textInputAction: TextInputAction.send,
                            onSubmitted: (_) => _send(),
                            decoration: const InputDecoration(
                              hintText: 'Ask a study question or paste code...',
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              filled: false,
                              contentPadding: EdgeInsets.symmetric(vertical: 12),
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: sendState.isSending
                              ? IconButton.filledTonal(
                                  onPressed: () => ref
                                      .read(chatControllerProvider.notifier)
                                      .cancelPending(),
                                  icon: const Icon(Icons.stop_rounded),
                                  tooltip: 'Stop generating',
                                )
                              : IconButton.filled(
                                  onPressed: _send,
                                  icon: const Icon(Icons.arrow_upward_rounded),
                                  tooltip: 'Send message',
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
