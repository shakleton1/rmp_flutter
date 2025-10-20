import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../models/chat_message.dart';
import '../../services/chat_service.dart';

class ChatHistoryScreen extends StatefulWidget {
  const ChatHistoryScreen({super.key, required this.chatService});

  final SupabaseChatService chatService;

  @override
  State<ChatHistoryScreen> createState() => _ChatHistoryScreenState();
}

class _HistoryDetailSheet extends StatelessWidget {
  const _HistoryDetailSheet({
    required this.chatService,
    required this.userId,
    required this.threadId,
    required this.createdAt,
    required this.userMessageId,
    required this.userContent,
  });

  final SupabaseChatService chatService;
  final String userId;
  final String threadId;
  final DateTime createdAt;
  final String userMessageId;
  final String userContent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DraggableScrollableSheet(
      initialChildSize: 0.5,
      minChildSize: 0.35,
      maxChildSize: 0.9,
      builder: (context, controller) {
        return Container(
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withAlpha((0.18 * 255).round()),
                blurRadius: 32,
                offset: const Offset(0, -12),
              ),
            ],
          ),
          child: FutureBuilder<List<ChatMessage>>(
            future: chatService.fetchMessages(userId, threadId),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(child: Text('Ошибка: ${snapshot.error}'));
              }
              final messages = snapshot.data ?? [];
              final assistantReply =
                  _findAssistantReply(messages, userMessageId, createdAt);

              return ListView(
                controller: controller,
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
                children: [
                  Center(
                    child: Container(
                      width: 46,
                      height: 4,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.onSurface
                            .withAlpha((0.16 * 255).round()),
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Ваш запрос',
                    style: theme.textTheme.titleSmall
                        ?.copyWith(color: theme.colorScheme.primary),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      color: theme.colorScheme.surfaceContainerHighest
                          .withAlpha((0.6 * 255).round()),
                    ),
                    child: Text(
                      userContent,
                      style: theme.textTheme.bodyLarge,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Ответ GPT',
                    style: theme.textTheme.titleSmall
                        ?.copyWith(color: theme.colorScheme.secondary),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      color: theme.colorScheme.surfaceContainerHigh,
                    ),
                    child: Text(
                      assistantReply?.content ?? 'Ответ не найден.',
                      style: theme.textTheme.bodyLarge,
                    ),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }

  ChatMessage? _findAssistantReply(
    List<ChatMessage> messages,
    String userMessageId,
    DateTime userMessageTime,
  ) {
    var userIndex = -1;
    for (var i = 0; i < messages.length; i++) {
      if (messages[i].id == userMessageId) {
        userIndex = i;
        break;
      }
    }
    if (userIndex != -1) {
      for (var i = userIndex + 1; i < messages.length; i++) {
        final message = messages[i];
        if (message.role == ChatRole.assistant) {
          return message;
        }
      }
    }
    for (final message in messages) {
      if (message.role == ChatRole.assistant &&
          !message.createdAt.isBefore(userMessageTime)) {
        return message;
      }
    }
    for (final message in messages.reversed) {
      if (message.role == ChatRole.assistant) {
        return message;
      }
    }
    return null;
  }
}

class _ChatHistoryScreenState extends State<ChatHistoryScreen> {
  late Future<List<Map<String, dynamic>>> _historyFuture;
  final TextEditingController _searchController = TextEditingController();
  List<Map<String, dynamic>> _history = const [];
  List<Map<String, dynamic>> _filteredHistory = const [];

  @override
  void initState() {
    super.initState();
    _historyFuture = _loadHistory();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  Future<List<Map<String, dynamic>>> _loadHistory() {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) {
      return Future.value(const []);
    }
    return widget.chatService.fetchHistory(user.id);
  }

  void _onSearchChanged() {
    final query = _searchController.text.trim().toLowerCase();
    if (query.isEmpty) {
      setState(() {
        _filteredHistory = _history;
      });
      return;
    }
    setState(() {
      _filteredHistory = _history
          .where((item) => (item['content'] as String? ?? '')
              .toLowerCase()
              .contains(query))
          .toList();
    });
  }

  Future<void> _openHistoryDetail(Map<String, dynamic> record) async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;
    final threadId = record['thread_id']?.toString();
    final messageId = record['id']?.toString();
    if (threadId == null || messageId == null) return;
    final createdAt =
        DateTime.tryParse(record['created_at']?.toString() ?? '') ??
            DateTime.now();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _HistoryDetailSheet(
        chatService: widget.chatService,
        userId: user.id,
        threadId: threadId,
        createdAt: createdAt,
        userMessageId: messageId,
        userContent: record['content'] as String? ?? '',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('История чатов')),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _historyFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Ошибка: ${snapshot.error}'));
          }
          final items = snapshot.data ?? [];
          _history = items;
          if (_searchController.text.isEmpty) {
            _filteredHistory = items;
          }
          if (_history.isEmpty) {
            return const Center(child: Text('История пуста.'));
          }
          final results = _filteredHistory;
          if (results.isEmpty) {
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                  child: TextField(
                    controller: _searchController,
                    decoration: const InputDecoration(
                      hintText: 'Поиск по истории',
                      prefixIcon: Icon(Icons.search),
                    ),
                  ),
                ),
                const Expanded(
                  child: Center(child: Text('Ничего не найдено.')),
                ),
              ],
            );
          }
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                child: TextField(
                  controller: _searchController,
                  decoration: const InputDecoration(
                    hintText: 'Поиск по истории',
                    prefixIcon: Icon(Icons.search),
                  ),
                ),
              ),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                  itemCount: results.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 16),
                  itemBuilder: (context, index) {
                    final record = results[index];
                    final createdAt = DateTime.tryParse(
                          record['created_at']?.toString() ?? '',
                        ) ??
                        DateTime.now();
                    return GestureDetector(
                      onTap: () => _openHistoryDetail(record),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 350),
                        curve: Curves.easeOut,
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(24),
                          gradient: LinearGradient(
                            colors: [
                              Theme.of(context).colorScheme.surface,
                              Theme.of(context)
                                  .colorScheme
                                  .surfaceContainerHighest
                                  .withAlpha((0.5 * 255).round()),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              record['content'] as String? ?? '',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Icon(
                                  Icons.schedule,
                                  size: 16,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .primary
                                      .withAlpha((0.7 * 255).round()),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  '${createdAt.day.toString().padLeft(2, '0')}.${createdAt.month.toString().padLeft(2, '0')}.${createdAt.year} '
                                  '${createdAt.hour.toString().padLeft(2, '0')}:${createdAt.minute.toString().padLeft(2, '0')}',
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurface
                                            .withAlpha((0.6 * 255).round()),
                                      ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
