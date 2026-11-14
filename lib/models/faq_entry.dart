import 'package:cloud_firestore/cloud_firestore.dart';

class FaqEntry {
  FaqEntry({
    required this.id,
    required this.pergunta,
    required this.resposta,
    required this.categoria,
    required this.ordem,
    required this.atualizadoEm,
  });

  final String id;
  final String pergunta;
  final String resposta;
  final String categoria;
  final int ordem;
  final DateTime atualizadoEm;

  factory FaqEntry.fromDocument(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data()!;
    final timestamp = data['atualizadoEm'];
    return FaqEntry(
      id: document.id,
      pergunta: data['pergunta'] as String,
      resposta: data['resposta'] as String,
      categoria: data['categoria'] as String,
      ordem: data['ordem'] as int? ?? 0,
      atualizadoEm: timestamp is Timestamp
          ? timestamp.toDate()
          : DateTime.fromMillisecondsSinceEpoch(0),
    );
  }
}
