import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'firebase_options.dart';
import 'screens/admin_login_screen.dart';
import 'screens/admin_panel_screen.dart';
import 'screens/home_screen.dart';
import 'services/auth_service.dart';
import 'services/faq_service.dart';
import 'services/horarios_service.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const IfpiChatApp());
}

class IfpiChatApp extends StatefulWidget {
  const IfpiChatApp({super.key});

  @override
  State<IfpiChatApp> createState() => _IfpiChatAppState();
}

class _IfpiChatAppState extends State<IfpiChatApp> {
  ThemeMode _mode = ThemeMode.light;
  final _authService = AuthService();
  final _faqService = FaqService();
  final _horariosService = HorariosService();

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'NexIFPI',
    themeMode: _mode,
    theme: AppTheme.light(),
    darkTheme: AppTheme.dark(),
    routes: {
      '/': (_) => HomeScreen(onTheme: _toggleTheme),
      '/admin': (_) => AdminRouteScreen(
        authService: _authService,
        panelBuilder: (_) => _adminPanel(),
      ),
      '/admin/panel': (_) => AdminRouteScreen(
        authService: _authService,
        panelBuilder: (_) => _adminPanel(),
        protected: true,
      ),
    },
  );

  Widget _adminPanel() => AdminPanelScreen(
    authService: _authService,
    faqService: _faqService,
    horariosService: _horariosService,
  );

  void _toggleTheme() => setState(
    () => _mode = _mode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark,
  );
}
