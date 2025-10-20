import 'dart:math';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/chat_message.dart';

const messagesTable = 'messages';
const profilesTable = 'profiles';

class SupabaseChatService {
  SupabaseChatService(this._client);

  final SupabaseClient _client;

  Future<bool> ensureProfile(User user) async {
    try {
      await _client.from(profilesTable).upsert({
        'id': user.id,
        'email': user.email,
        'updated_at': DateTime.now().toIso8601String(),
      });
      return true;
    } on PostgrestException catch (error) {
      if (error.code == 'PGRST205' || error.code == '23503') {
        return false;
      }
      rethrow;
    } catch (_) {
      // ignore other rest errors when profile table is missing
      return false;
    }
  }

  Future<List<ChatMessage>> fetchMessages(String userId, String threadId) async {
    final response = await _client
        .from(messagesTable)
        .select()
        .eq('user_id', userId)
        .eq('thread_id', threadId)
        .order('created_at', ascending: true);
    final messages = (response as List<dynamic>)
        .map((row) => ChatMessage.fromMap(row as Map<String, dynamic>))
        .toList();
    messages.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return messages;
  }

  Future<void> insertMessage(
    String userId,
    String threadId,
    ChatMessage message,
  ) async {
    await _client.from(messagesTable).insert({
      ...message.toMap(userId),
      'thread_id': threadId,
    });
  }

  Future<void> deleteMessage(String messageId) async {
    await _client.from(messagesTable).delete().eq('id', messageId);
  }

  Future<List<Map<String, dynamic>>> fetchHistory(String userId) async {
    final response = await _client
        .from(messagesTable)
        .select('id, thread_id, content, created_at')
        .eq('user_id', userId)
        .eq('role', 'user')
        .order('created_at', ascending: false);
    return (response as List<dynamic>)
        .map((row) => Map<String, dynamic>.from(row as Map))
        .toList();
  }

  String generateThreadId() {
    final now = DateTime.now().millisecondsSinceEpoch;
    final random = (Random().nextDouble() * 1e6).round();
    return 'thread_${now}_$random';
  }
}
