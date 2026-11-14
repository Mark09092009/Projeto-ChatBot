import 'package:flutter/material.dart';

import '../models/faq_entry.dart';
import '../services/faq_service.dart';
import '../services/firestore_error_message.dart';
import '../widgets/faq_answer_text.dart';

class FaqScreen extends StatefulWidget {
  const FaqScreen({super.key, required this.service});

  final FaqService service;

  @override
  State<FaqScreen> createState() => _FaqScreenState();
}

class _FaqScreenState extends State<FaqScreen> {
  final _searchController = TextEditingController();
  late Stream<List<FaqEntry>> _entries;

  @override
  void initState() {
    super.initState();
    _entries = widget.service.watchEntries();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _retry() => setState(() => _entries = widget.service.watchEntries());

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
        child: TextField(
          controller: _searchController,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            labelText: 'Buscar no FAQ',
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: _searchController.text.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Limpar busca',
                    onPressed: () {
                      _searchController.clear();
                      setState(() {});
                    },
                    icon: const Icon(Icons.close_rounded),
                  ),
          ),
        ),
      ),
      Expanded(
        child: StreamBuilder<List<FaqEntry>>(
          stream: _entries,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return _MessageState(
                icon: Icons.cloud_off_outlined,
                message: firestoreReadErrorMessage(snapshot.error!, 'o FAQ'),
                actionLabel: 'Tentar novamente',
                onAction: _retry,
              );
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            final query = FaqService.normalizeText(_searchController.text);
            final entries = snapshot.data!
                .where(
                  (entry) =>
                      query.isEmpty ||
                      FaqService.normalizeText(
                        entry.pergunta,
                      ).contains(query) ||
                      FaqService.normalizeText(entry.resposta).contains(query),
                )
                .toList();
            if (entries.isEmpty) {
              return const _MessageState(
                icon: Icons.search_off_rounded,
                message: 'Nenhuma pergunta encontrada.',
              );
            }

            final groups = <String, List<FaqEntry>>{};
            for (final entry in entries) {
              groups.putIfAbsent(entry.categoria, () => []).add(entry);
            }
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                for (final group in groups.entries)
                  Card(
                    clipBehavior: Clip.antiAlias,
                    child: ExpansionTile(
                      title: Text(
                        group.key,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      children: [
                        for (final entry in group.value)
                          ExpansionTile(
                            title: Text(entry.pergunta),
                            childrenPadding: const EdgeInsets.fromLTRB(
                              16,
                              0,
                              16,
                              18,
                            ),
                            children: [
                              Align(
                                alignment: Alignment.centerLeft,
                                child: FaqAnswerText(
                                  text: entry.resposta,
                                  style: const TextStyle(height: 1.5),
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    ],
  );
}

class _MessageState extends StatelessWidget {
  const _MessageState({
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 40, color: Theme.of(context).colorScheme.primary),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center),
          if (actionLabel != null) ...[
            const SizedBox(height: 12),
            FilledButton(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ],
      ),
    ),
  );
}
