import 'package:flutter/material.dart';

import '../models/chat_message.dart';
import '../models/faq_entry.dart';
import '../models/horario_pdf.dart';
import '../widgets/chat_input.dart';
import '../widgets/chat_welcome.dart';
import '../widgets/message_bubble.dart';
import '../widgets/typing_indicator.dart';

class ChatScreen extends StatelessWidget {
  const ChatScreen({
    super.key,
    required this.messages,
    required this.typing,
    required this.input,
    required this.scroll,
    required this.onSend,
    required this.suggestions,
    required this.onOpenSchedule,
  });

  final List<ChatMessage> messages;
  final bool typing;
  final TextEditingController input;
  final ScrollController scroll;
  final ValueChanged<String> onSend;
  final List<FaqEntry> suggestions;
  final ValueChanged<HorarioPdf> onOpenSchedule;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final width = constraints.maxWidth > 800 ? 800.0 : constraints.maxWidth;
      return Center(
        child: SizedBox(
          width: width,
          child: Column(
            children: [
              Expanded(
                child: messages.isEmpty
                    ? ChatWelcome(
                        suggestions: suggestions
                            .take(4)
                            .map((item) => item.pergunta)
                            .toList(),
                        onSuggestionSelected: onSend,
                      )
                    : ListView.builder(
                        controller: scroll,
                        padding: const EdgeInsets.fromLTRB(20, 24, 20, 18),
                        itemCount: messages.length + (typing ? 1 : 0),
                        itemBuilder: (context, index) {
                          if (index == messages.length) {
                            return const TypingIndicator();
                          }
                          final message = messages[index];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 14),
                            child: MessageBubble(
                              text: message.text,
                              user: message.user,
                              time: message.time,
                              schedule: message.schedule,
                              isError: message.isError,
                              onRetry: message.retryText == null
                                  ? null
                                  : () => onSend(message.retryText!),
                              onOpenSchedule: message.schedule == null
                                  ? null
                                  : () => onOpenSchedule(message.schedule!),
                            ),
                          );
                        },
                      ),
              ),
              ChatInput(controller: input, onSend: () => onSend(input.text)),
            ],
          ),
        ),
      );
    },
  );
}
