import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/models/horario_pdf.dart';
import 'package:flutter_application_1/services/faq_service.dart';
import 'package:flutter_application_1/services/firestore_client.dart';
import 'package:flutter_application_1/services/firestore_error_message.dart';
import 'package:flutter_application_1/widgets/faq_answer_text.dart';

void main() {
  test('valida períodos letivos e lê anos numéricos legados', () {
    expect(HorarioPdf.isValidAcademicPeriod('2026.1'), isTrue);
    expect(HorarioPdf.isValidAcademicPeriod('2026.2'), isTrue);
    expect(HorarioPdf.isValidAcademicPeriod('2026'), isFalse);
    expect(HorarioPdf.isValidAcademicPeriod('2026.3'), isFalse);
    expect(HorarioPdf.isValidAcademicPeriod('26.1'), isFalse);
    expect(HorarioPdf.readAcademicPeriod('2027.2'), '2027.2');
    expect(HorarioPdf.readAcademicPeriod(2026), '2026');
    expect(HorarioPdf.readAcademicPeriod(2026.1), '2026.1');
  });

  test('normaliza salas numéricas legadas para duas casas', () {
    expect(HorarioPdf.readRoom(1), '01');
    expect(HorarioPdf.readRoom('1'), '01');
    expect(HorarioPdf.readRoom('01'), '01');
    expect(() => HorarioPdf.readRoom(100), throwsFormatException);
  });

  test('gera e valida nomes de horário no formato oficial', () {
    final name = HorarioPdf.fileNameFor(
      serie: 3,
      curso: 'Informática',
      sala: '01',
    );

    expect(name, '3-informatica-Sala-01.pdf');
    expect(HorarioPdf.parseFileName(name), isNotNull);
    expect(HorarioPdf.parseFileName('3-Informática-Sala-01.pdf'), isNull);
    expect(HorarioPdf.parseFileName('3-Informatica-Sala-1.pdf'), isNull);
  });

  test('gera e interpreta arquivo identificado por período do curso', () {
    final name = HorarioPdf.fileNameFor(
      periodo: 5,
      curso: 'Sistemas de Informação',
      sala: '02',
    );

    expect(name, 'Periodo-5-sistemas-de-informacao-Sala-02.pdf');
    expect(HorarioPdf.fileNamePattern.hasMatch(name), isTrue);
    expect(HorarioPdf.parseFileName(name)?.serie, isNull);
    expect(HorarioPdf.parseFileName(name)?.periodo, 5);
    expect(
      HorarioPdf.documentId(
        serie: 2,
        curso: 'Informática',
        sala: '01',
        anoLetivo: '2026.1',
      ),
      '2026.1_2_informatica_sala01',
    );
    expect(
      HorarioPdf.documentId(
        periodo: 5,
        curso: 'Sistemas de Informação',
        sala: '02',
        anoLetivo: '2026.1',
      ),
      '2026.1_periodo5_sistemas-de-informacao_sala02',
    );
    expect(HorarioPdf.isValidClassIdentifier(serie: 2), isTrue);
    expect(HorarioPdf.isValidClassIdentifier(periodo: 5), isTrue);
    expect(HorarioPdf.isValidClassIdentifier(serie: 2, periodo: 5), isFalse);
    expect(HorarioPdf.isValidClassIdentifier(), isFalse);
  });

  test(
    'identifica links HTTPS de FAQ e mantém esquemas inseguros como texto',
    () {
      final segments = FaqAnswerText.parseSegments(
        'Portal [IFPI](https://ifpi.edu.br) ou https://example.org. '
        '[inseguro](javascript:alert)',
      );
      final links = segments.where((segment) => segment.url != null).toList();

      expect(links.map((segment) => segment.text), [
        'IFPI',
        'https://example.org',
      ]);
      expect(links.map((segment) => segment.url), [
        'https://ifpi.edu.br',
        'https://example.org',
      ]);
      expect(
        segments.any(
          (segment) => segment.text == '[inseguro](javascript:alert)',
        ),
        isTrue,
      );
    },
  );

  testWidgets('abre o link do FAQ ao tocar no texto', (tester) async {
    const channel = MethodChannel('plugins.flutter.io/url_launcher');
    final calls = <MethodCall>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
      call,
    ) async {
      calls.add(call);
      return true;
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        null,
      ),
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: FaqAnswerText(text: '[IFPI](https://ifpi.edu.br)'),
        ),
      ),
    );
    await tester.tap(find.byType(SelectableText));
    await tester.pumpAndSettle();

    expect(calls, hasLength(1));
    expect(calls.single.method, 'launch');
    expect((calls.single.arguments as Map)['url'], 'https://ifpi.edu.br');
  });

  test('valida apenas URLs HTTPS de compartilhamento de arquivos do Drive', () {
    expect(
      HorarioPdf.isValidDriveShareUrl(
        'https://drive.google.com/file/d/abc_123-file/view?usp=sharing',
      ),
      isTrue,
    );
    expect(
      HorarioPdf.isValidDriveShareUrl(
        'https://drive.google.com/open?id=abc_123-file',
      ),
      isTrue,
    );
    expect(
      HorarioPdf.isValidDriveShareUrl(
        'https://drive.google.com/uc?export=download&id=abc_123-file',
      ),
      isTrue,
    );
    expect(
      HorarioPdf.isValidDriveShareUrl(
        'http://drive.google.com/file/d/abc_123-file/view',
      ),
      isFalse,
    );
    expect(
      HorarioPdf.isValidDriveShareUrl(
        'https://drive.google.com.evil.example/file/d/abc123/view',
      ),
      isFalse,
    );
    expect(
      HorarioPdf.isValidDriveShareUrl(
        'https://drive.google.com/drive/folders/abc123',
      ),
      isFalse,
    );
  });

  test('responde FAQ com correspondência relevante e ignora pergunta vaga', () {
    final service = FaqService();

    expect(
      service.matchQuestion(initialFaq, 'Como faço matrícula?')?.categoria,
      'Matrícula e documentos',
    );
    expect(service.matchQuestion(initialFaq, 'Como faço?'), isNull);
  });

  test(
    'apresenta erros de leitura do Firestore sem confundir com lista vazia',
    () {
      expect(
        firestoreReadErrorMessage(
          FirebaseException(
            plugin: 'cloud_firestore',
            code: 'permission-denied',
          ),
          'os horários',
        ),
        contains('regras'),
      );
      expect(
        firestoreReadErrorMessage(
          FirebaseException(plugin: 'cloud_firestore', code: 'unavailable'),
          'o FAQ',
        ),
        contains('Sem conexão'),
      );
      expect(
        firestoreReadErrorMessage(
          FirebaseException(plugin: 'cloud_firestore', code: 'not-found'),
          'o FAQ',
        ),
        contains(nexifpiFirestoreDatabaseId),
      );
    },
  );
}
