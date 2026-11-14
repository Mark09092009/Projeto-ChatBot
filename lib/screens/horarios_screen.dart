import 'package:flutter/material.dart';

import '../models/horario_pdf.dart';
import '../services/horarios_service.dart';
import '../services/firestore_error_message.dart';
import 'pdf_viewer_screen.dart';

class HorariosScreen extends StatefulWidget {
  const HorariosScreen({super.key, required this.service});

  final HorariosService service;

  @override
  State<HorariosScreen> createState() => _HorariosScreenState();
}

class _HorariosScreenState extends State<HorariosScreen> {
  final _searchController = TextEditingController();
  late Stream<List<HorarioPdf>> _horarios;
  int? _serie;
  int? _periodo;
  String? _curso;
  String? _sala;

  @override
  void initState() {
    super.initState();
    _horarios = widget.service.watchHorarios();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _retry() => setState(() => _horarios = widget.service.watchHorarios());

  @override
  Widget build(BuildContext context) => StreamBuilder<List<HorarioPdf>>(
    stream: _horarios,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return _StateMessage(
          icon: Icons.cloud_off_outlined,
          text: firestoreReadErrorMessage(snapshot.error!, 'os horários'),
          action: FilledButton(
            onPressed: _retry,
            child: const Text('Tentar novamente'),
          ),
        );
      }
      if (!snapshot.hasData) {
        return const Center(child: CircularProgressIndicator());
      }
      final all = snapshot.data!;
      if (all.isEmpty) {
        return const _StateMessage(
          icon: Icons.calendar_month_outlined,
          text: 'Nenhum horário publicado ainda.',
        );
      }

      final courses = all.map((item) => item.curso).toSet().toList()..sort();
      final rooms = all.map((item) => item.sala).toSet().toList()..sort();
      final periods =
          all.map((item) => item.periodo).whereType<int>().toSet().toList()
            ..sort();
      final visible = all.where((item) {
        final query = _normalize(_searchController.text);
        final matchesText =
            query.isEmpty ||
            _normalize(
              '${item.curso} ${item.serie ?? ''} ${item.periodo ?? ''} ${item.sala} ${item.anoLetivo} ${item.nomeArquivo}',
            ).contains(query);
        return matchesText &&
            (_serie == null || item.serie == _serie) &&
            (_periodo == null || item.periodo == _periodo) &&
            (_curso == null || item.curso == _curso) &&
            (_sala == null || item.sala == _sala);
      }).toList();

      return Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: 'Buscar curso, turma, sala ou ano',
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
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    SizedBox(
                      width: 140,
                      child: DropdownButtonFormField<int?>(
                        initialValue: _serie,
                        decoration: const InputDecoration(labelText: 'Série'),
                        items: [
                          const DropdownMenuItem<int?>(
                            value: null,
                            child: Text('Todas'),
                          ),
                          for (var serie = 1; serie <= 3; serie++)
                            DropdownMenuItem(
                              value: serie,
                              child: Text('$serieª série'),
                            ),
                        ],
                        onChanged: (value) => setState(() {
                          _serie = value;
                          if (value != null) _periodo = null;
                        }),
                      ),
                    ),
                    SizedBox(
                      width: 170,
                      child: DropdownButtonFormField<int?>(
                        initialValue: _periodo,
                        decoration: const InputDecoration(
                          labelText: 'Período do curso',
                        ),
                        items: [
                          const DropdownMenuItem<int?>(
                            value: null,
                            child: Text('Todos'),
                          ),
                          for (final period in periods)
                            DropdownMenuItem(
                              value: period,
                              child: Text('$periodº período'),
                            ),
                        ],
                        onChanged: (value) => setState(() {
                          _periodo = value;
                          if (value != null) _serie = null;
                        }),
                      ),
                    ),
                    SizedBox(
                      width: 200,
                      child: DropdownButtonFormField<String?>(
                        initialValue: courses.contains(_curso) ? _curso : null,
                        decoration: const InputDecoration(labelText: 'Curso'),
                        items: [
                          const DropdownMenuItem<String?>(
                            value: null,
                            child: Text('Todos'),
                          ),
                          for (final course in courses)
                            DropdownMenuItem(
                              value: course,
                              child: Text(course),
                            ),
                        ],
                        onChanged: (value) => setState(() => _curso = value),
                      ),
                    ),
                    SizedBox(
                      width: 150,
                      child: DropdownButtonFormField<String?>(
                        initialValue: rooms.contains(_sala) ? _sala : null,
                        decoration: const InputDecoration(labelText: 'Sala'),
                        items: [
                          const DropdownMenuItem<String?>(
                            value: null,
                            child: Text('Todas'),
                          ),
                          for (final room in rooms)
                            DropdownMenuItem(value: room, child: Text(room)),
                        ],
                        onChanged: (value) => setState(() => _sala = value),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: visible.isEmpty
                ? const _StateMessage(
                    icon: Icons.search_off_rounded,
                    text: 'Nenhuma turma corresponde aos filtros.',
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    itemCount: visible.length,
                    itemBuilder: (context, index) {
                      final horario = visible[index];
                      return Card(
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          leading: CircleAvatar(
                            backgroundColor: Theme.of(
                              context,
                            ).colorScheme.primaryContainer,
                            foregroundColor: Theme.of(
                              context,
                            ).colorScheme.onPrimaryContainer,
                            child: const Icon(Icons.picture_as_pdf_outlined),
                          ),
                          title: Text(
                            horario.turmaLabel,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text('Ano letivo ${horario.anoLetivo}'),
                          trailing: IconButton(
                            tooltip: 'Abrir horário em PDF',
                            onPressed: () => _openPdf(horario),
                            icon: const Icon(Icons.open_in_new_rounded),
                          ),
                          onTap: () => _openPdf(horario),
                        ),
                      );
                    },
                  ),
          ),
        ],
      );
    },
  );

  void _openPdf(HorarioPdf horario) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PdfViewerScreen(horario: horario),
      ),
    );
  }

  String _normalize(String value) => value
      .toLowerCase()
      .replaceAll(RegExp('[áàâãä]'), 'a')
      .replaceAll(RegExp('[éèêë]'), 'e')
      .replaceAll(RegExp('[íìîï]'), 'i')
      .replaceAll(RegExp('[óòôõö]'), 'o')
      .replaceAll(RegExp('[úùûü]'), 'u')
      .replaceAll('ç', 'c')
      .trim();
}

class _StateMessage extends StatelessWidget {
  const _StateMessage({required this.icon, required this.text, this.action});

  final IconData icon;
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 42, color: Theme.of(context).colorScheme.primary),
          const SizedBox(height: 12),
          Text(text, textAlign: TextAlign.center),
          if (action != null) ...[const SizedBox(height: 12), action!],
        ],
      ),
    ),
  );
}
