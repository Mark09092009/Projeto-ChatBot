import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';

import 'package:flutter_application_1/main.dart';

void main() {
  testWidgets('adapta o estado vazio a uma tela de celular', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const IfpiChatApp());
    await tester.pumpAndSettle();

    expect(find.text('Olá! Eu sou o NexIFPI'), findsOneWidget);
    expect(find.byType(OutlinedButton), findsNWidgets(4));
    expect(tester.takeException(), isNull);
  });

  testWidgets('exibe a tela principal e envia uma pergunta', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const IfpiChatApp());

    expect(find.text('Olá! Eu sou o NexIFPI'), findsOneWidget);
    expect(find.text('Escreva sua pergunta...'), findsOneWidget);
    expect(find.text('Como faço matrícula no IFPI?'), findsOneWidget);

    await tester.enterText(
      find.byType(TextField),
      'Quais cursos o IFPI oferece?',
    );
    await tester.tap(find.byTooltip('Enviar'));
    await tester.pump(const Duration(milliseconds: 900));
    expect(find.text('Quais cursos o IFPI oferece?'), findsOneWidget);
  });
}
