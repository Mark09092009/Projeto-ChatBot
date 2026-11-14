import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/faq_entry.dart';
import '../models/horario_pdf.dart';
import '../services/auth_service.dart';
import '../services/faq_service.dart';
import '../services/horarios_service.dart';

class AdminPanelScreen extends StatelessWidget {
  const AdminPanelScreen({
    super.key,
    required this.authService,
    required this.horariosService,
    required this.faqService,
  });

  final AuthService authService;
  final HorariosService horariosService;
  final FaqService faqService;

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 2,
    child: Scaffold(
      appBar: AppBar(
        title: const Text('Painel NexIFPI'),
        actions: [
          IconButton(
            tooltip: 'Sair da conta administrativa',
            onPressed: () async {
              try {
                await authService.signOut();
                if (context.mounted) {
                  Navigator.of(
                    context,
                  ).pushNamedAndRemoveUntil('/', (route) => false);
                }
              } on FirebaseAuthException {
                if (context.mounted) {
                  _showMessage(context, 'Não foi possível encerrar a sessão.');
                }
              }
            },
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
        bottom: const TabBar(
          tabs: [
            Tab(icon: Icon(Icons.picture_as_pdf_outlined), text: 'Horários'),
            Tab(icon: Icon(Icons.quiz_outlined), text: 'FAQ'),
          ],
        ),
      ),
      body: TabBarView(
        children: [
          _HorariosAdminSection(service: horariosService),
          _FaqAdminSection(service: faqService),
        ],
      ),
    ),
  );
}

class _HorariosAdminSection extends StatefulWidget {
  const _HorariosAdminSection({required this.service});

  final HorariosService service;

  @override
  State<_HorariosAdminSection> createState() => _HorariosAdminSectionState();
}

class _HorariosAdminSectionState extends State<_HorariosAdminSection> {
  final _searchController = TextEditingController();
  late Stream<List<HorarioPdf>> _horarios;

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
  Widget build(BuildContext context) => Column(
    children: [
      Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FilledButton.icon(
              onPressed: _upload,
              icon: const Icon(Icons.link_rounded),
              label: const Text('Publicar horário em PDF'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Buscar horário',
                prefixIcon: Icon(Icons.search_rounded),
              ),
            ),
          ],
        ),
      ),
      Expanded(
        child: StreamBuilder<List<HorarioPdf>>(
          stream: _horarios,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return _AdminStateMessage(
                message: _serviceError(snapshot.error!),
                action: FilledButton(
                  onPressed: _retry,
                  child: const Text('Tentar novamente'),
                ),
              );
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final query = _normalize(_searchController.text);
            final items = snapshot.data!
                .where(
                  (item) => _normalize(
                    '${item.turmaLabel} ${item.anoLetivo} ${item.nomeArquivo}',
                  ).contains(query),
                )
                .toList();
            if (items.isEmpty) {
              return _AdminStateMessage(
                message: snapshot.data!.isEmpty
                    ? 'Nenhum horário publicado ainda.'
                    : 'Nenhum horário corresponde à busca.',
              );
            }
            return ListView.builder(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 20),
              itemCount: items.length,
              itemBuilder: (context, index) {
                final item = items[index];
                return Card(
                  child: ListTile(
                    title: Text(
                      item.turmaLabel,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text('${item.anoLetivo} • ${item.nomeArquivo}'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'Editar horário',
                          onPressed: () => _edit(item),
                          icon: const Icon(Icons.edit_outlined),
                        ),
                        IconButton(
                          tooltip: 'Excluir horário',
                          onPressed: () => _delete(item),
                          icon: const Icon(Icons.delete_outline_rounded),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    ],
  );

  Future<void> _upload() async {
    final uploaded = await showDialog<bool>(
      context: context,
      builder: (context) => _HorarioUploadDialog(service: widget.service),
    );
    if (uploaded == true && mounted) {
      _showMessage(context, 'Horário publicado com sucesso.');
    }
  }

  Future<void> _edit(HorarioPdf horario) async {
    final updated = await showDialog<bool>(
      context: context,
      builder: (context) =>
          _HorarioUploadDialog(service: widget.service, horario: horario),
    );
    if (updated == true && mounted) {
      _showMessage(context, 'Horário atualizado com sucesso.');
    }
  }

  Future<void> _delete(HorarioPdf item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir horário?'),
        content: Text(
          'O registro ${item.nomeArquivo} será removido do NexIFPI. '
          'O PDF armazenado no Google Drive permanecerá lá.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await widget.service.deleteHorario(item);
      if (mounted) _showMessage(context, 'Horário excluído.');
    } catch (error) {
      if (mounted) _showMessage(context, _serviceError(error));
    }
  }

  String _normalize(String value) => value.toLowerCase().trim();
}

class _HorarioUploadDialog extends StatefulWidget {
  const _HorarioUploadDialog({required this.service, this.horario});

  final HorariosService service;
  final HorarioPdf? horario;

  @override
  State<_HorarioUploadDialog> createState() => _HorarioUploadDialogState();
}

class _HorarioUploadDialogState extends State<_HorarioUploadDialog> {
  final _formKey = GlobalKey<FormState>();
  final _course = TextEditingController();
  final _room = TextEditingController();
  final _year = TextEditingController();
  final _driveUrl = TextEditingController();
  final _period = TextEditingController();
  String _grouping = 'serie';
  int _series = 1;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final horario = widget.horario;
    if (horario == null) return;
    _course.text = horario.curso;
    _room.text = horario.sala;
    _year.text = horario.anoLetivo;
    _driveUrl.text = horario.url;
    if (horario.periodo != null) {
      _grouping = 'periodo';
      _period.text = horario.periodo.toString();
    } else {
      _series = horario.serie ?? 1;
    }
  }

  @override
  void dispose() {
    _course.dispose();
    _room.dispose();
    _year.dispose();
    _driveUrl.dispose();
    _period.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final roomNumber = int.parse(_room.text);
    if (roomNumber < 1 || roomNumber > 99) {
      setState(() => _error = 'A sala deve ser um número entre 01 e 99.');
      return;
    }
    final room = roomNumber.toString().padLeft(2, '0');
    final academicPeriod = _year.text.trim();
    final course = _course.text.trim();
    final serie = _grouping == 'serie' ? _series : null;
    final periodo = _grouping == 'periodo'
        ? int.tryParse(_period.text.trim())
        : null;
    if (!HorarioPdf.isValidClassIdentifier(serie: serie, periodo: periodo)) {
      setState(() => _error = 'Informe uma série ou período válido.');
      return;
    }
    final fileName = HorarioPdf.fileNameFor(
      serie: serie,
      periodo: periodo,
      curso: course,
      sala: room,
    );
    if (!HorarioPdf.fileNamePattern.hasMatch(fileName)) {
      setState(
        () => _error = 'Não foi possível gerar um nome de arquivo válido.',
      );
      return;
    }
    final url = _driveUrl.text.trim();
    if (!HorarioPdf.isValidDriveShareUrl(url)) {
      setState(
        () => _error =
            'Informe um link HTTPS válido de compartilhamento de arquivo do Google Drive.',
      );
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final existing = await widget.service.getHorarioFor(
        serie: serie,
        periodo: periodo,
        curso: course,
        sala: room,
        anoLetivo: academicPeriod,
      );
      var replace = false;
      if (existing != null && existing.id != widget.horario?.id) {
        if (!mounted) return;
        replace =
            await showDialog<bool>(
              context: context,
              builder: (context) => AlertDialog(
                title: const Text('Turma já publicada'),
                content: Text(
                  'Deseja substituir o horário de ${existing.turmaLabel} '
                  'para $academicPeriod?',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text('Cancelar'),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: const Text('Substituir'),
                  ),
                ],
              ),
            ) ??
            false;
        if (!replace) return;
      }

      final userId = AuthService().currentUser?.uid;
      if (userId == null) throw const AdminAccessDeniedException();
      await widget.service.saveHorario(
        serie: serie,
        periodo: periodo,
        curso: course,
        sala: room,
        anoLetivo: academicPeriod,
        nomeArquivo: fileName,
        url: url,
        atualizadoPor: userId,
        substituir: replace,
        existingId: widget.horario?.id,
      );
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) setState(() => _error = _serviceError(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String get _fileNamePreview {
    final serie = _grouping == 'serie' ? _series : null;
    final periodo = _grouping == 'periodo'
        ? int.tryParse(_period.text.trim())
        : null;
    if (!HorarioPdf.isValidClassIdentifier(serie: serie, periodo: periodo)) {
      return 'Informe o período do curso para gerar o nome.';
    }
    return HorarioPdf.fileNameFor(
      serie: serie,
      periodo: periodo,
      curso: _course.text,
      sala: _room.text,
    );
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(
      widget.horario == null ? 'Publicar horário em PDF' : 'Editar horário',
    ),
    content: SizedBox(
      width: 440,
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: _grouping,
                decoration: const InputDecoration(
                  labelText: 'Organização da turma',
                ),
                items: [
                  const DropdownMenuItem(
                    value: 'serie',
                    child: Text('Série (ensino médio)'),
                  ),
                  const DropdownMenuItem(
                    value: 'periodo',
                    child: Text('Período do curso (superior)'),
                  ),
                ],
                onChanged: (value) =>
                    setState(() => _grouping = value ?? 'serie'),
              ),
              const SizedBox(height: 12),
              if (_grouping == 'serie')
                DropdownButtonFormField<int>(
                  initialValue: _series,
                  decoration: const InputDecoration(labelText: 'Série'),
                  items: [
                    for (var value = 1; value <= 3; value++)
                      DropdownMenuItem(
                        value: value,
                        child: Text('$valueª série'),
                      ),
                  ],
                  onChanged: (value) => setState(() => _series = value ?? 1),
                )
              else
                TextFormField(
                  controller: _period,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Período do curso',
                    hintText: '1',
                    helperText: 'Informe o número do período (ex.: 1, 2, 3).',
                  ),
                  validator: (value) {
                    if (_grouping != 'periodo') return null;
                    final period = int.tryParse(value ?? '');
                    return period == null || period < 1
                        ? 'Informe um período do curso maior que zero.'
                        : null;
                  },
                ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _course,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Curso'),
                onChanged: (_) => setState(() {}),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Informe o curso.'
                    : HorarioPdf.cursoSlug(value).isEmpty
                    ? 'Informe um curso válido.'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _room,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(2),
                ],
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'Sala',
                  hintText: '01',
                ),
                validator: (value) {
                  final room = int.tryParse(value ?? '');
                  return room == null || room < 1 || room > 99
                      ? 'Informe uma sala entre 01 e 99.'
                      : null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _year,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                  LengthLimitingTextInputFormatter(6),
                ],
                decoration: const InputDecoration(
                  labelText: 'Período letivo',
                  hintText: '2026.1',
                  helperText: 'Use o formato AAAA.1 ou AAAA.2',
                ),
                validator: (value) =>
                    value == null || !HorarioPdf.isValidAcademicPeriod(value)
                    ? 'Informe um período no formato AAAA.1 ou AAAA.2.'
                    : null,
              ),
              const SizedBox(height: 12),
              InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Nome do arquivo PDF',
                ),
                child: Text(
                  _fileNamePreview,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _driveUrl,
                keyboardType: TextInputType.url,
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(
                  labelText: 'Link de compartilhamento do Google Drive',
                  hintText: 'https://drive.google.com/file/d/.../view',
                  prefixIcon: Icon(Icons.link_rounded),
                  helperText:
                      'Configure “Qualquer pessoa com o link” como leitor no Drive. O app não verifica a permissão nem a disponibilidade do arquivo.',
                ),
                validator: (value) =>
                    value == null || !HorarioPdf.isValidDriveShareUrl(value)
                    ? 'Informe um link HTTPS de arquivo do Google Drive.'
                    : null,
              ),
              if (_error != null)
                Semantics(
                  liveRegion: true,
                  child: Text(
                    _error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: _loading ? null : () => Navigator.pop(context, false),
        child: const Text('Cancelar'),
      ),
      FilledButton(
        onPressed: _loading ? null : _save,
        child: _loading
            ? const SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Text(widget.horario == null ? 'Publicar' : 'Salvar alterações'),
      ),
    ],
  );
}

class _FaqAdminSection extends StatefulWidget {
  const _FaqAdminSection({required this.service});

  final FaqService service;

  @override
  State<_FaqAdminSection> createState() => _FaqAdminSectionState();
}

class _FaqAdminSectionState extends State<_FaqAdminSection> {
  late Stream<List<FaqEntry>> _entries;
  bool _seeding = false;

  @override
  void initState() {
    super.initState();
    _entries = widget.service.watchEntries();
  }

  void _retry() => setState(() => _entries = widget.service.watchEntries());

  @override
  Widget build(BuildContext context) => StreamBuilder<List<FaqEntry>>(
    stream: _entries,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return _AdminStateMessage(
          message: _serviceError(snapshot.error!),
          action: FilledButton(
            onPressed: _retry,
            child: const Text('Tentar novamente'),
          ),
        );
      }
      if (!snapshot.hasData) {
        return const Center(child: CircularProgressIndicator());
      }
      final entries = snapshot.data!;
      return Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.end,
              children: [
                if (entries.isEmpty)
                  OutlinedButton.icon(
                    onPressed: _seeding ? null : _seed,
                    icon: const Icon(Icons.library_add_outlined),
                    label: Text(
                      _seeding ? 'Publicando FAQ...' : 'Publicar FAQ inicial',
                    ),
                  ),
                FilledButton.icon(
                  onPressed: () => _edit(),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Nova pergunta'),
                ),
              ],
            ),
          ),
          Expanded(
            child: entries.isEmpty
                ? const _AdminStateMessage(
                    message: 'Nenhuma pergunta cadastrada no FAQ.',
                  )
                : _buildGroups(entries),
          ),
        ],
      );
    },
  );

  Widget _buildGroups(List<FaqEntry> entries) {
    final groups = <String, List<FaqEntry>>{};
    for (final entry in entries) {
      groups.putIfAbsent(entry.categoria, () => []).add(entry);
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 20),
      children: [
        for (final group in groups.entries)
          Card(
            clipBehavior: Clip.antiAlias,
            child: ExpansionTile(
              title: Text(
                '${group.key} (${group.value.length})',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              children: [
                for (var index = 0; index < group.value.length; index++)
                  ListTile(
                    title: Text(group.value[index].pergunta),
                    subtitle: Text(group.value[index].resposta, maxLines: 2),
                    trailing: Wrap(
                      children: [
                        IconButton(
                          tooltip: 'Mover para cima',
                          onPressed: index == 0
                              ? null
                              : () => _move(group.value, index, -1),
                          icon: const Icon(Icons.arrow_upward_rounded),
                        ),
                        IconButton(
                          tooltip: 'Mover para baixo',
                          onPressed: index == group.value.length - 1
                              ? null
                              : () => _move(group.value, index, 1),
                          icon: const Icon(Icons.arrow_downward_rounded),
                        ),
                        IconButton(
                          tooltip: 'Editar pergunta',
                          onPressed: () => _edit(group.value[index]),
                          icon: const Icon(Icons.edit_outlined),
                        ),
                        IconButton(
                          tooltip: 'Excluir pergunta',
                          onPressed: () => _delete(group.value[index]),
                          icon: const Icon(Icons.delete_outline_rounded),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Future<void> _seed() async {
    setState(() => _seeding = true);
    try {
      await widget.service.seedInitialFaq();
      if (mounted) _showMessage(context, 'FAQ inicial publicado.');
    } catch (error) {
      if (mounted) _showMessage(context, _serviceError(error));
    } finally {
      if (mounted) setState(() => _seeding = false);
    }
  }

  Future<void> _edit([FaqEntry? entry]) async {
    try {
      final entries = await widget.service.getEntries();
      if (!mounted) return;
      final categoryOrder = entries
          .where(
            (item) =>
                item.categoria == (entry?.categoria ?? faqCategories.first),
          )
          .length;
      final saved = await showDialog<bool>(
        context: context,
        builder: (context) => _FaqEditorDialog(
          service: widget.service,
          entry: entry,
          initialOrder: entry?.ordem ?? categoryOrder,
        ),
      );
      if (saved == true && mounted) {
        _showMessage(context, 'Pergunta salva.');
      }
    } catch (error) {
      if (mounted) _showMessage(context, _serviceError(error));
    }
  }

  Future<void> _move(List<FaqEntry> current, int index, int delta) async {
    final reordered = List<FaqEntry>.of(current);
    final otherIndex = index + delta;
    final item = reordered.removeAt(index);
    reordered.insert(otherIndex, item);
    try {
      await widget.service.reorder(reordered);
    } catch (error) {
      if (mounted) _showMessage(context, _serviceError(error));
    }
  }

  Future<void> _delete(FaqEntry entry) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir pergunta?'),
        content: Text(entry.pergunta),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await widget.service.deleteEntry(entry.id);
      if (mounted) _showMessage(context, 'Pergunta excluída.');
    } catch (error) {
      if (mounted) _showMessage(context, _serviceError(error));
    }
  }
}

class _FaqEditorDialog extends StatefulWidget {
  const _FaqEditorDialog({
    required this.service,
    required this.initialOrder,
    this.entry,
  });

  final FaqService service;
  final FaqEntry? entry;
  final int initialOrder;

  @override
  State<_FaqEditorDialog> createState() => _FaqEditorDialogState();
}

class _FaqEditorDialogState extends State<_FaqEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _question;
  late final TextEditingController _answer;
  late final TextEditingController _order;
  late String _category;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _question = TextEditingController(text: widget.entry?.pergunta);
    _answer = TextEditingController(text: widget.entry?.resposta);
    _order = TextEditingController(
      text: '${widget.entry?.ordem ?? widget.initialOrder}',
    );
    _category = widget.entry?.categoria ?? faqCategories.first;
  }

  @override
  void dispose() {
    _question.dispose();
    _answer.dispose();
    _order.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.service.saveEntry(
        id: widget.entry?.id,
        pergunta: _question.text,
        resposta: _answer.text,
        categoria: _category,
        ordem: int.parse(_order.text),
      );
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) setState(() => _error = _serviceError(error));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.entry == null ? 'Nova pergunta' : 'Editar pergunta'),
    content: SizedBox(
      width: 500,
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _question,
                decoration: const InputDecoration(labelText: 'Pergunta'),
                validator: _required,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _answer,
                minLines: 4,
                maxLines: 8,
                decoration: const InputDecoration(
                  labelText: 'Resposta',
                  helperText:
                      'Links: URL direta ou [texto](https://...). Também aceitamos mailto: e tel:.',
                ),
                validator: _required,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _category,
                decoration: const InputDecoration(labelText: 'Categoria'),
                items: [
                  for (final category in faqCategories)
                    DropdownMenuItem(value: category, child: Text(category)),
                ],
                onChanged: (value) =>
                    setState(() => _category = value ?? faqCategories.first),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _order,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(labelText: 'Ordem'),
                validator: (value) => int.tryParse(value ?? '') == null
                    ? 'Informe a ordem.'
                    : null,
              ),
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
            ],
          ),
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: _saving ? null : () => Navigator.pop(context, false),
        child: const Text('Cancelar'),
      ),
      FilledButton(
        onPressed: _saving ? null : _save,
        child: _saving
            ? const SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Text('Salvar'),
      ),
    ],
  );

  String? _required(String? value) =>
      value == null || value.trim().isEmpty ? 'Preencha este campo.' : null;
}

class _AdminStateMessage extends StatelessWidget {
  const _AdminStateMessage({required this.message, this.action});

  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(message, textAlign: TextAlign.center),
          if (action != null) ...[const SizedBox(height: 12), action!],
        ],
      ),
    ),
  );
}

void _showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

String _serviceError(Object error) {
  if (error is FirebaseException) {
    return switch (error.code) {
      'permission-denied' =>
        'Acesso negado. Confirme se sua conta está cadastrada como administradora.',
      'unavailable' || 'network-request-failed' =>
        'Sem conexão com o Firebase. Verifique a internet e tente novamente.',
      'object-not-found' =>
        'O registro ou recurso solicitado não foi encontrado.',
      _ => 'Não foi possível concluir a operação. Tente novamente.',
    };
  }
  if (error is AdminAccessDeniedException) {
    return 'Sua sessão administrativa expirou. Entre novamente.';
  }
  if (error is HorarioAlreadyExistsException) {
    return 'Esta turma já possui um horário publicado.';
  }
  if (error is InvalidHorarioUrlException) {
    return 'Informe um link HTTPS válido de compartilhamento do Google Drive.';
  }
  if (error is InvalidAcademicPeriodException) {
    return 'Informe um período no formato AAAA.1 ou AAAA.2.';
  }
  if (error is InvalidHorarioClassException) {
    return 'Informe somente uma série válida ou um período de curso válido.';
  }
  return 'Não foi possível concluir a operação. Tente novamente.';
}
