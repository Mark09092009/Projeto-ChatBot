import 'dart:async';

import 'package:flutter/material.dart';

import 'models/horario.dart';

import 'dart:convert';
import 'package:http/http.dart' as http;

import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const IfpiChatApp());
}

class IfpiChatApp extends StatefulWidget {
  const IfpiChatApp({super.key});

  @override
  State<IfpiChatApp> createState() => _IfpiChatAppState();
}

class _IfpiChatAppState extends State<IfpiChatApp> {
  ThemeMode mode = ThemeMode.light;

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'ChatBot IFPI',
    themeMode: mode,
    theme: _theme(Brightness.light),
    darkTheme: _theme(Brightness.dark),
    themeAnimationDuration: Duration.zero,
    home: IfpiShell(
      onTheme: () => setState(
        () => mode = mode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark,
      ),
    ),
  );

  ThemeData _theme(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final scheme =
        ColorScheme.fromSeed(
          seedColor: const Color(0xFF1F8A4C),
          brightness: brightness,
        ).copyWith(
          surface: dark ? const Color(0xFF151D18) : const Color(0xFFFFFFFF),
          surfaceContainerLowest: dark
              ? const Color(0xFF101511)
              : const Color(0xFFF4F8F5),
          surfaceContainerLow: dark
              ? const Color(0xFF19221C)
              : const Color(0xFFFFFFFF),
          outline: dark ? const Color(0xFF3D4B41) : const Color(0xFFD1DED5),
        );
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: dark
          ? const Color(0xFF101713)
          : const Color(0xFFF4F8F5),
      dividerTheme: DividerThemeData(color: scheme.outlineVariant),
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: scheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: dark ? const Color(0xFF202B24) : Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: ButtonStyle(
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: 20, vertical: 13),
          ),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          textStyle: const WidgetStatePropertyAll(
            TextStyle(inherit: false, fontWeight: FontWeight.w700),
          ),
          elevation: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.pressed)) return 1;
            if (states.contains(WidgetState.hovered)) return 3;
            return 2;
          }),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: ButtonStyle(
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          ),
          foregroundColor: WidgetStatePropertyAll(scheme.primary),
          side: WidgetStateProperty.resolveWith((states) {
            final color = states.contains(WidgetState.disabled)
                ? scheme.outline
                : scheme.primary;
            return BorderSide(color: color, width: 1.4);
          }),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          textStyle: const WidgetStatePropertyAll(
            TextStyle(inherit: false, fontWeight: FontWeight.w700),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: ButtonStyle(
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          ),
          foregroundColor: WidgetStatePropertyAll(scheme.primary),
          textStyle: const WidgetStatePropertyAll(
            TextStyle(inherit: false, fontWeight: FontWeight.w700),
          ),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        height: 76,
        elevation: 4,
        indicatorColor: scheme.primary,
        indicatorShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          return TextStyle(
            inherit: false,
            color: states.contains(WidgetState.selected)
                ? scheme.onPrimary
                : scheme.onSurfaceVariant,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          return IconThemeData(
            color: states.contains(WidgetState.selected)
                ? scheme.onPrimary
                : scheme.onSurfaceVariant,
          );
        }),
      ),
    );
  }
}

class IfpiShell extends StatefulWidget {
  const IfpiShell({super.key, required this.onTheme});
  final VoidCallback onTheme;

  @override
  State<IfpiShell> createState() => _IfpiShellState();
}

class _IfpiShellState extends State<IfpiShell> {
  int page = 0;
  bool admin = false;
  bool typing = false;
  final input = TextEditingController();
  final scroll = ScrollController();
  final messages = <ChatMessage>[
    const ChatMessage(
      'Olá! Sou o assistente virtual do IFPI. Posso ajudar com cursos, campi, horários de turmas e informações institucionais.',
      false,
      'agora',
    ),
  ];
  final horarios = <Horario>[
    Horario(
      id: 100,
      turma: 'INFO2026-1',
      disciplina: 'Banco de Dados',
      professor: 'Fernanda Alves',
      sala: 'Lab. Informática 01',
      dia: 'Segunda-feira',
      horario: '07:30 - 09:10',
    ),
  ];

  static const faqs = <FaqItem>[
    FaqItem(
      'Como faço matrícula?',
      'O processo é online, pelo Portal do Estudante. Acompanhe o e-mail e o portal para prazos e documentos conforme o edital.',
    ),
    FaqItem(
      'Quais são os campi do IFPI?',
      'O IFPI está presente em várias cidades do Piauí, incluindo Teresina Central, Paulistana, Picos, Parnaíba e Floriano.',
    ),
    FaqItem(
      'Como consultar horários de aulas?',
      'Faça login como administrador e importe os horários. Depois, pergunte no ChatBot pela turma, disciplina ou professor.',
    ),
    FaqItem(
      'Documentos necessários para ingresso',
      'Geralmente são solicitados RG, CPF, foto 3x4, comprovante de residência e histórico escolar. Consulte o edital vigente.',
    ),
    FaqItem(
      'O IFPI oferece cursos EAD?',
      'Sim. O IFPI oferece cursos a distância em diversas áreas. Consulte o site oficial para ver as ofertas atuais.',
    ),
    FaqItem(
      'Como solicitar documentos e certificados?',
      'Pelo Portal do Estudante ou diretamente na secretaria do campus.',
    ),
  ];

  @override
  void dispose() {
    input.dispose();
    scroll.dispose();
    super.dispose();
  }

  void select(int index) {
    var target = index;
    if (index == 2 && admin) target = 3;
    if (index == 3 && !admin) target = 2;
    setState(() => page = target);
  }

  void login() => setState(() {
    admin = true;
    page = 3;
  });

  // Função para enviar os dados para o n8n via POST e retornar a resposta
  Future<String> enviarParaN8n(String mensagemUsuario) async {
    
    // !! >> A url utilizada é direcionada à conexão via USB
    
    // - Usando Apenas Webscraper
    //final url = Uri.parse('http://127.0.0.1:5678/webhook/a9bd3954-75c8-4446-abc5-887e2a6c1a5f');
    //final url = Uri.parse('http://127.0.0.1:5678/webhook-test/a9bd3954-75c8-4446-abc5-887e2a6c1a5f');
    
    // - Usando Google docs USB
    //final url = Uri.parse('http://127.0.0.1:5678/webhook/f72e439c-e5ab-45cd-8aa5-5b3a3da9071f');
    final url = Uri.parse('http://localhost:5678/webhook-test/f72e439c-e5ab-45cd-8aa5-5b3a3da9071f');

    // - Usando Google docs
    //final url = Uri.parse('http://localhost:5678/webhook/f72e439c-e5ab-45cd-8aa5-5b3a3da9071f');
    //final url = Uri.parse('http://localhost:5678/webhook-test/f72e439c-e5ab-45cd-8aa5-5b3a3da9071f');


    try {
      final dados = {
        'mensagem': mensagemUsuario,
        'usuarioId': '12345',
        'timestamp': DateTime.now().toIso8601String(),
      };

      final resposta = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(dados),
      );

      if (resposta.statusCode == 200) {
        print('Sucesso! Resposta do n8n: ${resposta.body}');
        
        // Tenta decodificar o JSON recebido do n8n
        try {
          final decoded = jsonDecode(resposta.body);
          // Ajuste aqui conforme a chave que o n8n está a retornar (ex: 'resposta' ou 'output')
          if (decoded is Map && decoded.containsKey('resposta')) {
            return decoded['resposta'].toString();
          } else if (decoded is Map && decoded.containsKey('output')) {
            return decoded['output'].toString();
          }
          return resposta.body; // Se for texto puro ou outro formato
        } catch (_) {
          return resposta.body; // Se não for JSON válido, retorna o texto bruto
        }
      } else {
        return 'Erro na requisição ao servidor (${resposta.statusCode}).';
      }
    } catch (e) {
      print('Erro de conexão com o n8n: $e');
      return 'Não foi possível conectar ao assistente inteligente.';
    }
  }

  void send() async {
    final text = input.text.trim();
    if (text.isEmpty) return;

    setState(() {
      messages.add(ChatMessage(text, true, now()));
      input.clear();
      typing = true;
    });
    bottom();

    // 1. Aguarda a resposta real vinda do n8n
    final respostaN8n = await enviarParaN8n(text);

    if (!mounted) return;

    final schedule = findSchedule(text);
    
    // 2. Adiciona a resposta real do n8n no chat
    setState(() {
      typing = false;
      messages.add(
        ChatMessage(respostaN8n, false, now(), schedule: schedule),
      );
    });
    bottom();
  }

  Horario? findSchedule(String text) {
    final lower = text.toLowerCase();
    if (!lower.contains('horário') &&
        !lower.contains('horario') &&
        !lower.contains('aula')) {
      return null;
    }
    for (final item in horarios) {
      if (lower.contains(item.turma.toLowerCase()) ||
          lower.contains(item.disciplina.toLowerCase().split(' ').first) ||
          lower.contains(item.professor.toLowerCase().split(' ').first)) {
        return item;
      }
    }
    return horarios.isEmpty ? null : horarios.first;
  }

  String answer(String text) {
    final lower = text.toLowerCase();
    if (lower.contains('horário') ||
        lower.contains('horario') ||
        lower.contains('aula')) {
      return horarios.isEmpty
          ? 'Ainda não há horários cadastrados. O administrador precisa importar um arquivo para que eu possa responder.'
          : 'Encontrei o horário solicitado:';
    }
    if (lower.contains('curso') ||
        lower.contains('técnico') ||
        lower.contains('tecnico')) {
      return 'O IFPI oferece cursos técnicos presenciais e a distância, além de graduações em áreas como Informática, Administração, Enfermagem e Mecânica.';
    }
    if (lower.contains('matrícula') ||
        lower.contains('matricula') ||
        lower.contains('ingresso')) {
      return 'A matrícula é realizada pelo Portal do Estudante após a aprovação no processo seletivo. Confira os prazos do edital vigente.';
    }
    if (lower.contains('campus') || lower.contains('campi')) {
      return 'O IFPI está presente em várias cidades do Piauí, como Teresina, Paulistana, Picos, Parnaíba e Floriano.';
    }
    return 'Posso ajudar com cursos, campi, matrículas e horários. Poderia detalhar um pouco mais sua pergunta?';
  }

  String now() {
    final value = DateTime.now();
    return '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';
  }

  void bottom() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (scroll.hasClients) {
      scroll.animateTo(
        scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    }
  });

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 850;
    return Scaffold(
      drawer: wide
          ? null
          : Drawer(
              child: SideBar(
                selected: page,
                admin: admin,
                onSelect: select,
                onTheme: widget.onTheme,
              ),
            ),
      body: SafeArea(
        child: Row(
          children: [
            if (wide)
              SideBar(
                selected: page,
                admin: admin,
                onSelect: select,
                onTheme: widget.onTheme,
              ),
            Expanded(
              child: Column(
                children: [
                  TopBar(
                    title: [
                      'ChatBot',
                      'Perguntas frequentes',
                      admin ? 'Gestão de horários' : 'Acesso administrativo',
                      'Gestão de horários',
                    ][page],
                    mobile: !wide,
                  ),
                  Expanded(child: content()),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              selectedIndex: page > 2 ? 2 : page,
              onDestinationSelected: select,
              destinations: [
                const NavigationDestination(
                  icon: Icon(Icons.chat_bubble_outline),
                  label: 'Chat',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.help_outline),
                  label: 'FAQ',
                ),
                NavigationDestination(
                  icon: Icon(
                    admin ? Icons.calendar_month_outlined : Icons.lock_outline,
                  ),
                  label: admin ? 'Gestão' : 'Admin',
                ),
              ],
            ),
    );
  }

  Widget content() => switch (page) {
    0 => ChatView(
      messages: messages,
      typing: typing,
      input: input,
      scroll: scroll,
      onSend: send,
    ),
    1 => FaqView(items: faqs, onChat: () => select(0)),
    2 => LoginView(onLogin: login),
    _ => AdminView(items: horarios, refresh: () => setState(() {})),
  };
}

class ChatMessage {
  const ChatMessage(this.text, this.user, this.time, {this.schedule});
  final String text;
  final bool user;
  final String time;
  final Horario? schedule;
}

class FaqItem {
  const FaqItem(this.question, this.answer);
  final String question;
  final String answer;
}

class TopBar extends StatelessWidget {
  const TopBar({super.key, required this.title, required this.mobile});
  final String title;
  final bool mobile;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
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
        const Icon(Icons.auto_awesome_rounded, color: Color(0xFF1F8A4C)),
        const SizedBox(width: 10),
        Text(
          title,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Row(
            children: [
              Icon(Icons.circle, size: 8, color: Color(0xFF1F8A4C)),
              SizedBox(width: 6),
              Text(
                'Online',
                style: TextStyle(
                  color: Color(0xFF24683D),
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class SideBar extends StatelessWidget {
  const SideBar({
    super.key,
    required this.selected,
    required this.admin,
    required this.onSelect,
    required this.onTheme,
  });
  final int selected;
  final bool admin;
  final ValueChanged<int> onSelect;
  final VoidCallback onTheme;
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
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 10),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: Color(0xFF1F8A4C),
                child: Text(
                  'IF',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'IFPI',
                    style: TextStyle(
                      color: Color(0xFF1F8A4C),
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    'ChatBot institucional',
                    style: TextStyle(fontSize: 10, color: Colors.grey),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 38),
        NavButton(
          icon: Icons.chat_bubble_outline_rounded,
          label: 'ChatBot',
          selected: selected == 0,
          onTap: () => onSelect(0),
        ),
        NavButton(
          icon: Icons.help_outline_rounded,
          label: 'FAQ',
          selected: selected == 1,
          onTap: () => onSelect(1),
        ),
        if (!admin)
          NavButton(
            icon: Icons.lock_outline_rounded,
            label: 'Admin',
            selected: selected == 2,
            onTap: () => onSelect(2),
          ),
        if (admin)
          NavButton(
            icon: Icons.calendar_month_outlined,
            label: 'Gestão de horários',
            selected: selected == 3,
            onTap: () => onSelect(3),
          ),
        const Spacer(),
        OutlinedButton.icon(
          onPressed: onTheme,
          icon: const Icon(Icons.dark_mode_outlined, size: 18),
          label: const Text('Alternar tema'),
          style: OutlinedButton.styleFrom(alignment: Alignment.centerLeft),
        ),
      ],
    ),
  );
}

class NavButton extends StatelessWidget {
  const NavButton({
    super.key,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(13);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          color: selected ? scheme.primary : scheme.surfaceContainerLow,
          borderRadius: radius,
          border: Border.all(
            color: selected ? scheme.primary : scheme.outlineVariant,
            width: selected ? 1.5 : 1,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: scheme.primary.withValues(alpha: 0.24),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: radius,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              child: Row(
                children: [
                  Icon(
                    icon,
                    color: selected ? scheme.onPrimary : scheme.primary,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      label,
                      style: TextStyle(
                        inherit: false,
                        color: selected ? scheme.onPrimary : scheme.onSurface,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (selected)
                    Icon(
                      Icons.check_circle_rounded,
                      size: 18,
                      color: scheme.onPrimary,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ChatView extends StatelessWidget {
  const ChatView({
    super.key,
    required this.messages,
    required this.typing,
    required this.input,
    required this.scroll,
    required this.onSend,
  });
  final List<ChatMessage> messages;
  final bool typing;
  final TextEditingController input;
  final ScrollController scroll;
  final VoidCallback onSend;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      Expanded(
        child: ListView.builder(
          controller: scroll,
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 18),
          itemCount: messages.length + (typing ? 1 : 0),
          itemBuilder: (context, index) => index == messages.length
              ? const Padding(
                  padding: EdgeInsets.only(left: 48),
                  child: Text(
                    'Digitando...',
                    style: TextStyle(color: Colors.grey),
                  ),
                )
              : MessageBubble(message: messages[index]),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
        child: TextField(
          controller: input,
          onSubmitted: (_) => onSend(),
          textInputAction: TextInputAction.send,
          decoration: InputDecoration(
            hintText: 'Pergunte sobre o IFPI...',
            suffixIcon: Padding(
              padding: const EdgeInsets.all(6),
              child: IconButton.filled(
                onPressed: onSend,
                icon: const Icon(Icons.arrow_upward_rounded),
                tooltip: 'Enviar',
              ),
            ),
          ),
        ),
      ),
    ],
  );
}

class MessageBubble extends StatelessWidget {
  const MessageBubble({super.key, required this.message});
  final ChatMessage message;
  @override
  Widget build(BuildContext context) {
    final bubble = Container(
      padding: const EdgeInsets.fromLTRB(16, 13, 16, 10),
      decoration: BoxDecoration(
        color: message.user
            ? Theme.of(context).colorScheme.primaryContainer
            : Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            message.text,
            style: const TextStyle(fontSize: 14.5, height: 1.45),
          ),
          if (message.schedule != null) ScheduleCard(item: message.schedule!),
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              message.time,
              style: TextStyle(
                fontSize: 10,
                color: Theme.of(context).hintColor,
              ),
            ),
          ),
        ],
      ),
    );
    return Align(
      alignment: message.user ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        constraints: const BoxConstraints(maxWidth: 640),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: message.user
              ? MainAxisAlignment.end
              : MainAxisAlignment.start,
          children: [
            if (!message.user) const Avatar(icon: Icons.auto_awesome_rounded),
            Flexible(child: bubble),
            if (message.user)
              const Padding(
                padding: EdgeInsets.only(left: 8),
                child: Avatar(icon: Icons.person_outline_rounded),
              ),
          ],
        ),
      ),
    );
  }
}

class Avatar extends StatelessWidget {
  const Avatar({super.key, required this.icon});
  final IconData icon;
  @override
  Widget build(BuildContext context) => CircleAvatar(
    radius: 18,
    backgroundColor: const Color(0xFF1F8A4C),
    foregroundColor: Colors.white,
    child: Icon(icon, size: 18),
  );
}

class ScheduleCard extends StatelessWidget {
  const ScheduleCard({super.key, required this.item});
  final Horario item;
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(top: 10, bottom: 8),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Horário da turma ${item.turma}',
          style: const TextStyle(
            color: Color(0xFF1F8A4C),
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Text('${item.dia} • ${item.horario}'),
        Text('${item.disciplina} • ${item.professor}'),
        Text('Sala: ${item.sala}'),
      ],
    ),
  );
}

class FaqView extends StatelessWidget {
  const FaqView({super.key, required this.items, required this.onChat});
  final List<FaqItem> items;
  final VoidCallback onChat;
  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(24),
    children: [
      Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: const Color(0xFF1F8A4C),
          borderRadius: BorderRadius.circular(18),
        ),
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Respostas rápidas',
              style: TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
            SizedBox(height: 6),
            Text(
              'Encontre orientações para as dúvidas mais comuns.',
              style: TextStyle(color: Colors.white70),
            ),
          ],
        ),
      ),
      const SizedBox(height: 18),
      ...items.map(
        (item) => Card(
          child: ExpansionTile(
            title: Text(
              item.question,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            children: [Text(item.answer)],
          ),
        ),
      ),
      const SizedBox(height: 10),
      FilledButton.icon(
        onPressed: onChat,
        icon: const Icon(Icons.chat_bubble_outline),
        label: const Text('Falar com o ChatBot'),
      ),
    ],
  );
}

class LoginView extends StatefulWidget {
  const LoginView({super.key, required this.onLogin});
  final VoidCallback onLogin;
  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  final email = TextEditingController(text: 'admin@ifpi.edu.br');
  final password = TextEditingController(text: 'admin123');
  bool error = false;
  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: const Color(0xFF1F8A4C),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Center(
                    child: Text(
                      'IF',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'Acesso do administrador',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Gerencie os horários das turmas do IFPI',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey),
                ),
                const SizedBox(height: 24),
                if (error)
                  const Text(
                    'Email ou senha incorretos.',
                    style: TextStyle(color: Colors.red),
                  ),
                const SizedBox(height: 8),
                TextField(
                  controller: email,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    prefixIcon: Icon(Icons.mail_outline),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: password,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Senha',
                    prefixIcon: Icon(Icons.lock_outline),
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () {
                      if (email.text == 'admin@ifpi.edu.br' &&
                          password.text == 'admin123') {
                        widget.onLogin();
                      } else {
                        setState(() => error = true);
                      }
                    },
                    child: const Text('Entrar'),
                  ),
                ),
                TextButton(
                  onPressed: () {},
                  child: const Text('Esqueci minha senha'),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class AdminView extends StatelessWidget {
  const AdminView({super.key, required this.items, required this.refresh});
  final List<Horario> items;
  final VoidCallback refresh;
  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(24),
    children: [
      Row(
        children: [
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Gestão de horários',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
                ),
                SizedBox(height: 4),
                Text(
                  'Mantenha a agenda acadêmica pronta para o ChatBot.',
                  style: TextStyle(color: Colors.grey),
                ),
              ],
            ),
          ),
          FilledButton.icon(
            onPressed: () => dialog(context),
            icon: const Icon(Icons.add),
            label: const Text('Adicionar'),
          ),
        ],
      ),
      const SizedBox(height: 20),
      ImportCard(
        onImport: () {
          items
            ..clear()
            ..addAll(demo());
          refresh();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('5 horários importados com sucesso.')),
          );
        },
      ),
      const SizedBox(height: 20),
      Row(
        children: [
          Text(
            '${items.length} horários cadastrados',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          const Spacer(),
          if (items.isNotEmpty)
            TextButton.icon(
              onPressed: () {
                items.clear();
                refresh();
              },
              icon: const Icon(Icons.delete_outline),
              label: const Text('Limpar'),
            ),
        ],
      ),
      const SizedBox(height: 8),
      if (items.isEmpty)
        const EmptyAdmin()
      else
        ...items.map(
          (item) =>
              HorarioTile(item: item, onEdit: () => dialog(context, item)),
        ),
    ],
  );

  void dialog(BuildContext context, [Horario? existing]) {
    final turma = TextEditingController(text: existing?.turma);
    final disciplina = TextEditingController(text: existing?.disciplina);
    final professor = TextEditingController(text: existing?.professor);
    final sala = TextEditingController(text: existing?.sala);
    final dia = TextEditingController(text: existing?.dia);
    final horario = TextEditingController(text: existing?.horario);
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        actionsOverflowDirection: VerticalDirection.down,
        actionsOverflowButtonSpacing: 8,
        title: Text(existing == null ? 'Novo horário' : 'Editar horário'),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: SingleChildScrollView(
            child: Form(
              autovalidateMode: AutovalidateMode.onUserInteraction,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: turma,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                      labelText: 'Turma *',
                      hintText: 'Ex.: INFO2026-1',
                    ),
                    validator: requiredField,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: disciplina,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Disciplina *',
                      hintText: 'Ex.: Banco de Dados',
                    ),
                    validator: requiredField,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: professor,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Professor *',
                      hintText: 'Ex.: Fernanda Alves',
                    ),
                    validator: requiredField,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: sala,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Sala ou laboratório',
                      hintText: 'Ex.: Lab. Informática 01',
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: dia,
                          textCapitalization: TextCapitalization.words,
                          decoration: const InputDecoration(
                            labelText: 'Dia *',
                            hintText: 'Segunda-feira',
                          ),
                          validator: requiredField,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: horario,
                          keyboardType: TextInputType.datetime,
                          decoration: const InputDecoration(
                            labelText: 'Horário *',
                            hintText: '07:30 - 09:10',
                          ),
                          validator: requiredField,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              if ([
                turma,
                disciplina,
                professor,
                dia,
                horario,
              ].any((controller) => controller.text.trim().isEmpty)) {
                return;
              }
              final item =
                  existing ??
                  Horario(
                    id: DateTime.now().millisecondsSinceEpoch,
                    turma: '',
                    disciplina: '',
                    professor: '',
                    sala: '',
                    dia: '',
                    horario: '',
                  );
              item.turma = turma.text;
              item.disciplina = disciplina.text;
              item.professor = professor.text;
              item.sala = sala.text;
              item.dia = dia.text;
              item.horario = horario.text;
              if (existing == null) items.add(item);
              refresh();
              Navigator.pop(dialogContext);
            },
            child: const Text('Salvar'),
          ),
        ],
      ),
    ).then((_) {
      turma.dispose();
      disciplina.dispose();
      professor.dispose();
      sala.dispose();
      dia.dispose();
      horario.dispose();
    });
  }

  String? requiredField(String? value) =>
      value == null || value.trim().isEmpty ? 'Preencha este campo' : null;
}

class ImportCard extends StatelessWidget {
  const ImportCard({super.key, required this.onImport});
  final VoidCallback onImport;
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onImport,
    borderRadius: BorderRadius.circular(16),
    child: Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: const Color(0xFFE7F5EA),
        border: Border.all(color: const Color(0xFF1F8A4C), width: 1.5),
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Row(
        children: [
          Icon(Icons.upload_file_rounded, color: Color(0xFF1F8A4C), size: 34),
          SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Importar arquivo de horários',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1F8A4C),
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Toque para simular .xlsx, .xls ou .csv',
                  style: TextStyle(fontSize: 12, color: Color(0xFF477658)),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class HorarioTile extends StatelessWidget {
  const HorarioTile({super.key, required this.item, required this.onEdit});
  final Horario item;
  final VoidCallback onEdit;
  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      leading: const CircleAvatar(
        backgroundColor: Color(0xFFE3F3E7),
        child: Icon(Icons.calendar_month_outlined, color: Color(0xFF1F8A4C)),
      ),
      title: Text(
        item.turma,
        style: const TextStyle(
          fontWeight: FontWeight.w700,
          color: Color(0xFF1F8A4C),
        ),
      ),
      subtitle: Text(
        '${item.disciplina} • ${item.professor}\n${item.sala} • ${item.horario}',
      ),
      isThreeLine: true,
      trailing: IconButton(
        onPressed: onEdit,
        icon: const Icon(Icons.edit_outlined),
        tooltip: 'Editar',
      ),
    ),
  );
}

class EmptyAdmin extends StatelessWidget {
  const EmptyAdmin({super.key});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 70),
    child: Column(
      children: [
        Icon(Icons.folder_open_outlined, size: 56, color: Colors.grey.shade400),
        const SizedBox(height: 12),
        const Text(
          'Nenhum horário cadastrado',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        const Text(
          'Importe um arquivo ou adicione manualmente.',
          style: TextStyle(color: Colors.grey),
        ),
      ],
    ),
  );
}

List<Horario> demo() => [
  Horario(
    id: 1,
    turma: 'INFO2026-1',
    disciplina: 'Banco de Dados',
    professor: 'Fernanda Alves',
    sala: 'Lab. Informática 01',
    dia: 'Segunda-feira',
    horario: '07:30 - 09:10',
  ),
  Horario(
    id: 2,
    turma: 'INFO2026-1',
    disciplina: 'Programação Web',
    professor: 'João Silva',
    sala: 'Lab. Informática 03',
    dia: 'Terça-feira',
    horario: '09:20 - 11:00',
  ),
  Horario(
    id: 3,
    turma: 'ADM2026-1',
    disciplina: 'Gestão de Pessoas',
    professor: 'Ana Costa',
    sala: 'Sala 103',
    dia: 'Quarta-feira',
    horario: '14:00 - 15:40',
  ),
  Horario(
    id: 4,
    turma: 'ELE2026-2',
    disciplina: 'Circuitos Elétricos',
    professor: 'Carlos Souza',
    sala: 'Lab. Eletrônica',
    dia: 'Quinta-feira',
    horario: '08:00 - 09:40',
  ),
  Horario(
    id: 5,
    turma: 'MEC2026-2',
    disciplina: 'Mecânica dos Materiais',
    professor: 'Ricardo Lima',
    sala: 'Sala 301',
    dia: 'Sexta-feira',
    horario: '10:00 - 11:40',
  ),
];
