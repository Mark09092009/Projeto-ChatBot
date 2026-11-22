import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../models/chat_message.dart';
import '../models/faq_entry.dart';
import '../models/horario_pdf.dart';
import '../services/faq_service.dart';
import '../services/firestore_error_message.dart';
import '../services/horarios_service.dart';
import '../widgets/nav_button.dart';
import 'chat_screen.dart';
import 'faq_screen.dart';
import 'horarios_screen.dart';
import 'pdf_viewer_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.onTheme});

  final VoidCallback onTheme;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _faqService = FaqService();
  final _horariosService = HorariosService();
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _messages = <ChatMessage>[];
  int _page = 0;
  bool _typing = false;
  StreamSubscription<List<FaqEntry>>? _faqSubscription;
  List<FaqEntry> _suggestions = [
    initialFaq[0],
    initialFaq[4],
    initialFaq[6],
    initialFaq[16],
  ];

  @override
  void initState() {
    super.initState();
    try {
      _faqSubscription = _faqService.watchEntries().listen(
        (items) {
          if (mounted) setState(() => _suggestions = items);
        },
        onError: (Object error) =>
            debugPrint('Falha ao carregar sugestões do FAQ: $error'),
      );
    } on FirebaseException catch (error) {
      debugPrint('Firebase indisponível para o FAQ: ${error.code}');
    }
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    final subscription = _faqSubscription;
    if (subscription != null) unawaited(subscription.cancel());
    super.dispose();
  }

  void _selectPage(int index) => setState(() => _page = index);

  Future<void> _send([String? suggestion]) async {
    final text = (suggestion ?? _input.text).trim();
    if (text.isEmpty || _typing) return;

    setState(() {
      _messages.add(ChatMessage(text: text, user: true, time: _currentTime()));
      _input.clear();
      _typing = true;
    });
    _scrollToBottom();

    final apiResponseFuture = _sendToAssistent(text);
    final scheduleFuture = _findSchedule(text);
    final faqAnswer = _faqService.matchQuestion(_suggestions, text);
    final apiResponse = await apiResponseFuture;
    HorarioSearchResult? scheduleResult;
    Object? scheduleError;
    try {
      scheduleResult = await scheduleFuture;
    } on FirebaseException catch (error) {
      debugPrint('Falha ao consultar horários: ${error.code}');
      scheduleError = error;
    } on FormatException catch (error) {
      debugPrint('Dados inválidos ao consultar horários: $error');
      scheduleError = error;
    } on TypeError catch (error) {
      debugPrint('Dados inválidos ao consultar horários: $error');
      scheduleError = error;
    }
    if (!mounted) return;

    var response = apiResponse;
    HorarioPdf? schedule;
    var isError = _isApiError(apiResponse);
    final hasScheduleResult = scheduleResult?.isHorarioRequest == true;

    if (scheduleError != null) {
      response = firestoreReadErrorMessage(scheduleError, 'os horários');
      isError = true;
    } else if (hasScheduleResult) {
      isError = false;
      schedule = scheduleResult!.match;
      if (schedule != null) {
        response = 'Encontrei o horário publicado para ${schedule.turmaLabel}.';
      } else {
        final available = scheduleResult.available;
        response = available.isEmpty
            ? 'Ainda não há horários publicados. Consulte novamente mais tarde ou confirme com o setor responsável.'
            : 'Não encontrei essa turma. Estas são algumas turmas disponíveis: ${available.map((item) => item.turmaLabel).join('; ')}. Você também pode filtrar na área Horários.';
      }
    } else if (faqAnswer != null) {
      response = faqAnswer.resposta;
      isError = false;
    }

    setState(() {
      _typing = false;
      _messages.add(
        ChatMessage(
          text:
              scheduleError == null &&
                  _isApiError(apiResponse) &&
                  !hasScheduleResult &&
                  faqAnswer == null
              ? 'Não consegui obter uma resposta agora. Confira sua conexão e tente novamente.'
              : response,
          user: false,
          time: _currentTime(),
          schedule: schedule,
          isError: isError && !hasScheduleResult,
          retryText: isError ? text : null,
        ),
      );
    });
    _scrollToBottom();
  }

  Future<HorarioSearchResult?> _findSchedule(String question) async {
    return _horariosService.findForQuestion(question);
  }

  Future<String> _sendToAssistent(String message) async {
    final url = Uri.parse('https://vercelapis-xi.vercel.app/api/gerar');

    try {
      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          // !!! Restringir as requisições no api/index.py do Vercel para o domínio do projeto quando for hospedado:
          'x-api-secret': 'NEXifpi_20_Pro', 
        },
        body: jsonEncode({
          'prompt': message,
          // Se quiser enviar histórico no futuro, adicione 'historico': [...] aqui
        }),
      );

      final bodyUtf8 = utf8.decode(response.bodyBytes);

      if (response.statusCode != 200) {
        debugPrint('Erro API (${response.statusCode}): $bodyUtf8');
        return 'Erro na requisição ao servidor (${response.statusCode}).';
      }

      final decoded = jsonDecode(bodyUtf8);
      if (decoded is Map && decoded.containsKey('resposta')) {
        return decoded['resposta'].toString();
      }

      return bodyUtf8;
    } catch (error) {
      debugPrint('Erro de conexão com o servidor: $error');
      return 'Não foi possível conectar ao assistente inteligente.';
    }
  }

  bool _isApiError(String response) =>
      response.startsWith('Erro na requisição ao servidor') ||
      response == 'Não foi possível conectar ao assistente inteligente.';

  String _currentTime() {
    final value = DateTime.now();
    return '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';
  }

  void _scrollToBottom() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (_scroll.hasClients) {
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    }
  });

  void _openSchedule(HorarioPdf schedule) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PdfViewerScreen(horario: schedule),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 850;
    final title = switch (_page) {
      0 => 'Chat',
      1 => 'Perguntas frequentes',
      _ => 'Horários',
    };
    return Scaffold(
      drawer: wide
          ? null
          : Drawer(
              child: _SideBar(
                selected: _page,
                onSelect: _selectPage,
                onTheme: widget.onTheme,
                onAdminAccess: () => Navigator.of(context).pushNamed('/admin'),
              ),
            ),
      body: SafeArea(
        child: Row(
          children: [
            if (wide)
              _SideBar(
                selected: _page,
                onSelect: _selectPage,
                onTheme: widget.onTheme,
                onAdminAccess: () => Navigator.of(context).pushNamed('/admin'),
              ),
            Expanded(
              child: Column(
                children: [
                  _TopBar(title: title, mobile: !wide),
                  Expanded(child: _content()),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              selectedIndex: _page,
              onDestinationSelected: _selectPage,
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.chat_bubble_outline_rounded),
                  label: 'Chat',
                ),
                NavigationDestination(
                  icon: Icon(Icons.help_outline_rounded),
                  label: 'FAQ',
                ),
                NavigationDestination(
                  icon: Icon(Icons.calendar_month_outlined),
                  label: 'Horários',
                ),
              ],
            ),
    );
  }

  Widget _content() => switch (_page) {
    0 => ChatScreen(
      messages: _messages,
      typing: _typing,
      input: _input,
      scroll: _scroll,
      onSend: _send,
      suggestions: _suggestions,
      onOpenSchedule: _openSchedule,
    ),
    1 => FaqScreen(service: _faqService),
    _ => HorariosScreen(service: _horariosService),
  };
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.title, required this.mobile});
  final String title;
  final bool mobile;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surface,
      border: Border(bottom: BorderSide(color: Theme.of(context).dividerColor)),
    ),
    child: Row(
      children: [
        if (mobile)
          Builder(
            builder: (context) => IconButton(
              onPressed: () => Scaffold.of(context).openDrawer(),
              icon: const Icon(Icons.menu_rounded),
              tooltip: 'Abrir menu',
            ),
          ),
        CircleAvatar(
          radius: 21,
          backgroundColor: Theme.of(context).colorScheme.primary,
          foregroundColor: Theme.of(context).colorScheme.onPrimary,
          child: const Icon(Icons.auto_awesome_rounded, size: 21),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              RichText(
                text: TextSpan(
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontSize: 20, height: 1.1),
                  children: [
                    TextSpan(
                      text: 'Nex',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const TextSpan(
                      text: 'IFPI',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 3),
              Text(
                'Assistente virtual do IFPI',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        if (!mobile)
          Text(
            title,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
      ],
    ),
  );
}

class _SideBar extends StatelessWidget {
  const _SideBar({
    required this.selected,
    required this.onSelect,
    required this.onTheme,
    required this.onAdminAccess,
  });

  final int selected;
  final ValueChanged<int> onSelect;
  final VoidCallback onTheme;
  final VoidCallback onAdminAccess;

  @override
  Widget build(BuildContext context) => Container(
    width: 250,
    padding: const EdgeInsets.fromLTRB(16, 24, 16, 18),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surface,
      border: Border(right: BorderSide(color: Theme.of(context).dividerColor)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: Theme.of(context).colorScheme.primary,
                foregroundColor: Theme.of(context).colorScheme.onPrimary,
                child: const Icon(Icons.auto_awesome_rounded),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    RichText(
                      text: TextSpan(
                        style: Theme.of(context).textTheme.titleMedium,
                        children: [
                          TextSpan(
                            text: 'Nex',
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.primary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const TextSpan(
                            text: 'IFPI',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      'Assistente virtual do IFPI',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 30),
        NavButton(
          icon: Icons.chat_bubble_outline_rounded,
          label: 'Chat',
          selected: selected == 0,
          onTap: () => onSelect(0),
        ),
        NavButton(
          icon: Icons.help_outline_rounded,
          label: 'FAQ',
          selected: selected == 1,
          onTap: () => onSelect(1),
        ),
        NavButton(
          icon: Icons.calendar_month_outlined,
          label: 'Horários',
          selected: selected == 2,
          onTap: () => onSelect(2),
        ),
        const Spacer(),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: onTheme,
            icon: const Icon(Icons.dark_mode_outlined, size: 18),
            label: const Text('Alternar tema'),
          ),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: onAdminAccess,
            child: const Text('Acesso administrativo'),
          ),
        ),
      ],
    ),
  );
}
