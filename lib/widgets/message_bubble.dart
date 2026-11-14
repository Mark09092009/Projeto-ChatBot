import 'package:flutter/material.dart';

import '../models/horario_pdf.dart';
import 'faq_answer_text.dart';

class MessageBubble extends StatelessWidget {
  const MessageBubble({
    super.key,
    required this.text,
    required this.user,
    required this.time,
    this.schedule,
    this.isError = false,
    this.onRetry,
    this.onOpenSchedule,
  });

  final String text;
  final bool user;
  final String time;
  final HorarioPdf? schedule;
  final bool isError;
  final VoidCallback? onRetry;
  final VoidCallback? onOpenSchedule;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final background = isError
        ? scheme.errorContainer
        : user
        ? scheme.primaryContainer
        : scheme.surface;
    final foreground = isError ? scheme.onErrorContainer : scheme.onSurface;
    final bubble = Container(
      padding: const EdgeInsets.fromLTRB(16, 13, 16, 10),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.only(
          topLeft: const Radius.circular(18),
          topRight: const Radius.circular(18),
          bottomLeft: Radius.circular(user ? 18 : 5),
          bottomRight: Radius.circular(user ? 5 : 18),
        ),
        border: Border.all(
          color: isError
              ? scheme.error.withValues(alpha: 0.3)
              : scheme.outlineVariant,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (user)
            Text(
              text,
              style: TextStyle(fontSize: 14.5, height: 1.45, color: foreground),
            )
          else
            FaqAnswerText(
              text: text,
              style: TextStyle(fontSize: 14.5, height: 1.45, color: foreground),
            ),
          if (schedule != null)
            _ScheduleCard(item: schedule!, onOpen: onOpenSchedule),
          if (isError && onRetry != null)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Tentar novamente'),
              ),
            ),
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              time,
              style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
      child: Align(
        alignment: user ? Alignment.centerRight : Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!user) const _Avatar(icon: Icons.auto_awesome_rounded),
              Flexible(child: bubble),
              if (user)
                const Padding(
                  padding: EdgeInsets.only(left: 8),
                  child: _Avatar(icon: Icons.person_outline_rounded),
                ),
            ],
          ),
        ),
      ),
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, 8 * (1 - value)),
          child: child,
        ),
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.icon});
  final IconData icon;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: 8),
    child: CircleAvatar(
      radius: 18,
      backgroundColor: Theme.of(context).colorScheme.primary,
      foregroundColor: Theme.of(context).colorScheme.onPrimary,
      child: Icon(icon, size: 18),
    ),
  );
}

class _ScheduleCard extends StatelessWidget {
  const _ScheduleCard({required this.item, required this.onOpen});
  final HorarioPdf item;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(top: 10, bottom: 8),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Horário de ${item.turmaLabel}',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text('Ano letivo ${item.anoLetivo}'),
            ],
          ),
        ),
        const SizedBox(width: 8),
        FilledButton.tonalIcon(
          onPressed: onOpen,
          icon: const Icon(Icons.picture_as_pdf_outlined),
          label: const Text('Abrir PDF'),
        ),
      ],
    ),
  );
}
