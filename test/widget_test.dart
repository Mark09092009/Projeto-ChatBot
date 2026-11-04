import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';

import 'package:flutter_application_1/main.dart';

void main() {
  testWidgets('exibe a tela principal e envia uma pergunta', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const IfpiChatApp());

    expect(find.text('ChatBot'), findsOneWidget);
    expect(find.text('Pergunte sobre o IFPI...'), findsOneWidget);

    await tester.enterText(
      find.byType(TextField),
      'Quais cursos o IFPI oferece?',
    );
    await tester.tap(find.byTooltip('Enviar'));
    await tester.pump(const Duration(milliseconds: 900));
    expect(find.text('Quais cursos o IFPI oferece?'), findsOneWidget);
  });
}
