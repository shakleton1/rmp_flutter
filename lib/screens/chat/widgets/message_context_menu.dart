import 'dart:ui';

import 'package:flutter/material.dart';

import '../../../models/chat_message.dart';

enum MessageContextAction { copy, delete, cancel }

Future<MessageContextAction?> showMessageContextMenu(
  BuildContext context,
  ChatMessage message,
) {
  return showGeneralDialog<MessageContextAction>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'context_menu',
    pageBuilder: (context, animation, secondaryAnimation) {
      return FadeTransition(
        opacity: animation,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Scaffold(
            backgroundColor: Colors.black54,
            body: Center(
              child: ScaleTransition(
                scale: CurvedAnimation(
                  parent: animation,
                  curve: Curves.easeOutBack,
                ),
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 32),
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: IntrinsicWidth(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Действия',
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 16),
                        _ContextButton(
                          icon: Icons.copy,
                          label: 'Копировать',
                          onTap: () => Navigator.of(context)
                              .pop(MessageContextAction.copy),
                        ),
                        const SizedBox(height: 12),
                        _ContextButton(
                          icon: Icons.delete_outline,
                          label: 'Удалить',
                          onTap: () => Navigator.of(context)
                              .pop(MessageContextAction.delete),
                        ),
                        const SizedBox(height: 12),
                        _ContextButton(
                          icon: Icons.close,
                          label: 'Отмена',
                          onTap: () => Navigator.of(context)
                              .pop(MessageContextAction.cancel),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}

class _ContextButton extends StatelessWidget {
  const _ContextButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Ink(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          color: Theme.of(context)
              .colorScheme
              .primary
              .withAlpha((0.08 * 255).round()),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 20),
            const SizedBox(width: 12),
            Text(label),
          ],
        ),
      ),
    );
  }
}
