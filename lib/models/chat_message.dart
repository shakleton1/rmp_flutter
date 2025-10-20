enum ChatRole { user, assistant }

extension ChatRoleName on ChatRole {
  String get apiName => switch (this) {
        ChatRole.user => 'user',
        ChatRole.assistant => 'assistant',
      };
}

class ChatMessage {
  ChatMessage({
    required this.id,
    required this.content,
    required this.role,
    required this.createdAt,
  });

  final String id;
  final String content;
  final ChatRole role;
  final DateTime createdAt;

  factory ChatMessage.fromMap(Map<String, dynamic> data) {
    final roleValue = data['role'] as String? ?? 'assistant';
    return ChatMessage(
      id: data['id'].toString(),
      content: data['content'] as String? ?? '',
      role: roleValue == 'user' ? ChatRole.user : ChatRole.assistant,
      createdAt: DateTime.tryParse(data['created_at']?.toString() ?? '') ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toMap(String userId) {
    return {
      'id': id,
      'user_id': userId,
      'role': role.apiName,
      'content': content,
      'created_at': createdAt.toIso8601String(),
    };
  }
}
