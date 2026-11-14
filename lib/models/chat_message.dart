import '../models/horario_pdf.dart';

class ChatMessage {
  const ChatMessage({
    required this.text,
    required this.user,
    required this.time,
    this.schedule,
    this.isError = false,
    this.retryText,
  });

  final String text;
  final bool user;
  final String time;
  final HorarioPdf? schedule;
  final bool isError;
  final String? retryText;
}
