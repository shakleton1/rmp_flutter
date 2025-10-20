import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../app/app_scope.dart';
import '../../models/chat_message.dart';
import '../../services/chat_service.dart';
import '../../services/openai_service.dart';
import '../history/chat_history_screen.dart';
import '../profile/profile_screen.dart';
import 'widgets/message_bubble.dart';
import 'widgets/message_context_menu.dart';

const _threadPrefsKey = 'current_thread_id';

class ChatScreen extends StatefulWidget {
  const ChatScreen({
    super.key,
    required this.chatService,
    required this.openAIService,
  });

  final SupabaseChatService chatService;
  final OpenAIService openAIService;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> with TickerProviderStateMixin {
  final _listKey = GlobalKey<AnimatedListState>();
  final _messageController = TextEditingController();
  final _inputFocusNode = FocusNode();
  final List<ChatMessage> _messages = [];
  final Uuid _uuid = const Uuid();
  bool _isSending = false;
  bool _isLoading = true;
  String? _threadId;
  double _sendScale = 0.9;
  late SharedPreferences _prefs;

  @override
  void initState() {
    super.initState();
    unawaited(_initialize());
  }

  Future<void> _initialize() async {
    _prefs = await SharedPreferences.getInstance();
    final storedThread = _prefs.getString(_threadPrefsKey);
    final threadId = storedThread ?? widget.chatService.generateThreadId();
    await _prefs.setString(_threadPrefsKey, threadId);
    final user = Supabase.instance.client.auth.currentUser;
    if (user != null) {
      try {
        final messages = await widget.chatService.fetchMessages(
          user.id,
          threadId,
        );
        if (!mounted) return;
        _messages.addAll(messages);
      } catch (_) {}
    }
    if (mounted) {
      setState(() {
        _threadId = threadId;
        _isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    _messageController.dispose();
    _inputFocusNode.dispose();
    super.dispose();
  }

  Future<void> _handleSend() async {
    final text = _messageController.text.trim();
    if (text.isEmpty || _isSending) return;

    final appState = AppStateScope.read(context);
    if (!appState.canSendRequest) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Лимит запросов исчерпан.')));
      return;
    }

    final user = Supabase.instance.client.auth.currentUser;
    if (user == null || _threadId == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Авторизуйтесь повторно.')));
      return;
    }

    setState(() {
      _isSending = true;
    });

    final userMessage = ChatMessage(
      id: _uuid.v4(),
      content: text,
      role: ChatRole.user,
      createdAt: DateTime.now(),
    );
    _insertMessage(userMessage);
    _messageController.clear();
    _inputFocusNode.requestFocus();

    await widget.chatService.insertMessage(user.id, _threadId!, userMessage);
    await appState.recordRequest();

    try {
      final history = _messages.length > 16
          ? _messages.sublist(_messages.length - 16)
          : List<ChatMessage>.from(_messages);
      final completion = await widget.openAIService.sendChat(history);
      final aiMessage = ChatMessage(
        id: _uuid.v4(),
        content: completion,
        role: ChatRole.assistant,
        createdAt: DateTime.now(),
      );
      _insertMessage(aiMessage);
      await widget.chatService.insertMessage(user.id, _threadId!, aiMessage);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Ошибка: $error')));
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSending = false;
        });
      }
    }
  }

  void _insertMessage(ChatMessage message) {
    _messages.add(message);
    _listKey.currentState?.insertItem(
      _messages.length - 1,
      duration: const Duration(milliseconds: 350),
    );
  }

  Future<void> _showContextMenu(ChatMessage message) async {
    final action = await showMessageContextMenu(context, message);
    if (action == null || action == MessageContextAction.cancel) return;
    switch (action) {
      case MessageContextAction.copy:
        await Clipboard.setData(ClipboardData(text: message.content));
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('Скопировано.')));
        }
        break;
      case MessageContextAction.delete:
        final index = _messages.indexWhere(
          (element) => element.id == message.id,
        );
        if (index != -1) {
          final removed = _messages.removeAt(index);
          _listKey.currentState?.removeItem(
            index,
            (context, animation) => MessageBubble(
              message: removed,
              animation: animation,
              isMine: removed.role == ChatRole.user,
              onLongPress: () {},
            ),
            duration: const Duration(milliseconds: 250),
          );
          unawaited(widget.chatService.deleteMessage(message.id));
        }
        break;
      case MessageContextAction.cancel:
        break;
    }
  }

  Future<void> _startNewThread() async {
    if (_messages.isEmpty) {
      await _createThread();
      return;
    }
    for (var i = _messages.length - 1; i >= 0; i--) {
      final removed = _messages.removeAt(i);
      _listKey.currentState?.removeItem(
        i,
        (context, animation) => MessageBubble(
          message: removed,
          animation: animation,
          isMine: removed.role == ChatRole.user,
          onLongPress: () {},
        ),
        duration: const Duration(milliseconds: 200),
      );
    }
    await _createThread();
  }

  Future<void> _createThread() async {
    final newThread = widget.chatService.generateThreadId();
    await _prefs.setString(_threadPrefsKey, newThread);
    setState(() {
      _threadId = newThread;
    });
  }

  void _onMessageChanged(String value) {
    final trimmed = value.trim();
    setState(() {
      _sendScale = trimmed.isEmpty ? 0.9 : 1.0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            const SizedBox(width: 16),
            FilledButton.icon(
              onPressed: _startNewThread,
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                textStyle: Theme.of(
                  context,
                ).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.bold),
              ),
              icon: const Icon(Icons.auto_awesome, size: 16),
              label: const Text('Новый диалог'),
            ),
            const SizedBox(width: 16),
            const Text('GPT Диалоги'),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.history_toggle_off),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) =>
                      ChatHistoryScreen(chatService: widget.chatService),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.person),
            onPressed: () {
              Navigator.of(context).push(
                PageRouteBuilder(
                  pageBuilder: (_, animation, __) => FadeTransition(
                    opacity: animation,
                    child: const ProfileScreen(),
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: Stack(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 600),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  theme.colorScheme.primary.withAlpha((0.1 * 255).round()),
                  theme.colorScheme.secondary.withAlpha((0.12 * 255).round()),
                  theme.colorScheme.tertiary.withAlpha((0.08 * 255).round()),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
          ),
          Column(
            children: [
              Expanded(
                child: _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : AnimatedSwitcher(
                        duration: const Duration(milliseconds: 400),
                        child: _messages.isEmpty
                            ? _EmptyState(onCreate: _startNewThread)
                            : AnimatedList(
                                key: _listKey,
                                padding: const EdgeInsets.fromLTRB(
                                  20,
                                  20,
                                  20,
                                  120,
                                ),
                                initialItemCount: _messages.length,
                                itemBuilder: (context, index, animation) {
                                  final message = _messages[index];
                                  return MessageBubble(
                                    message: message,
                                    animation: animation,
                                    isMine: message.role == ChatRole.user,
                                    onLongPress: () =>
                                        _showContextMenu(message),
                                  );
                                },
                              ),
                      ),
              ),
              _buildInputArea(context),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInputArea(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      decoration: BoxDecoration(
        color: Theme.of(
          context,
        ).colorScheme.surface.withAlpha((0.92 * 255).round()),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha((0.08 * 255).round()),
            blurRadius: 24,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: TextFormField(
                controller: _messageController,
                focusNode: _inputFocusNode,
                minLines: 1,
                maxLines: 5,
                onChanged: _onMessageChanged,
                decoration: const InputDecoration(
                  hintText: 'Введите сообщение...',
                ),
              ),
            ),
            const SizedBox(width: 12),
            AnimatedScale(
              scale: _sendScale,
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOut,
              child: GestureDetector(
                onTapDown: (_) => setState(() => _sendScale = 0.85),
                onTapUp: (_) => setState(() => _sendScale = 1.0),
                onTapCancel: () => setState(() => _sendScale = 1.0),
                child: FilledButton(
                  onPressed: _isSending ? null : _handleSend,
                  child: _isSending
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(strokeWidth: 2.5),
                        )
                      : const Icon(Icons.send_rounded),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onCreate});

  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.auto_awesome, size: 72, color: Colors.white70),
          const SizedBox(height: 16),
          Text(
            'Создайте новый диалог',
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(color: Colors.white),
          ),
          const SizedBox(height: 12),
          FilledButton.tonal(onPressed: onCreate, child: const Text('Начать')),
        ],
      ),
    );
  }
}
