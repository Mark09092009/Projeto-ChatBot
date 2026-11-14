import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/faq_entry.dart';
import 'firestore_client.dart';

class FaqService {
  FaqService({FirebaseFirestore? firestore}) : _firestoreOverride = firestore;

  final FirebaseFirestore? _firestoreOverride;

  FirebaseFirestore get _firestore =>
      _firestoreOverride ?? createNexifpiFirestoreClient();

  CollectionReference<Map<String, dynamic>> get _collection =>
      _firestore.collection('faq');

  Stream<List<FaqEntry>> watchEntries() => _collection.snapshots().map(
    (snapshot) => _sorted(snapshot.docs.map(FaqEntry.fromDocument)),
  );

  Future<List<FaqEntry>> getEntries() async {
    final snapshot = await _collection.get();
    return _sorted(snapshot.docs.map(FaqEntry.fromDocument));
  }

  FaqEntry? matchQuestion(Iterable<FaqEntry> entries, String question) {
    const ignoredWords = {
      'a',
      'as',
      'ao',
      'aos',
      'de',
      'do',
      'dos',
      'da',
      'das',
      'e',
      'em',
      'eu',
      'faco',
      'faz',
      'fazer',
      'me',
      'o',
      'os',
      'para',
      'por',
      'qual',
      'quais',
      'que',
      'um',
      'uma',
      'como',
      'onde',
    };
    final queryTokens = normalizeText(question)
        .split(' ')
        .where((word) => word.isNotEmpty && !ignoredWords.contains(word))
        .toSet();
    if (queryTokens.isEmpty) return null;

    FaqEntry? best;
    var bestScore = 0.0;
    for (final entry in entries) {
      final faqTokens = normalizeText(entry.pergunta)
          .split(' ')
          .where((word) => word.isNotEmpty && !ignoredWords.contains(word))
          .toSet();
      if (faqTokens.isEmpty) continue;
      final overlap = queryTokens.intersection(faqTokens).length;
      final queryCoverage = overlap / queryTokens.length;
      final faqCoverage = overlap / faqTokens.length;
      final score = (queryCoverage + faqCoverage) / 2;
      if (score > bestScore) {
        best = entry;
        bestScore = score;
      }
    }
    return bestScore >= 0.45 ? best : null;
  }

  Future<void> saveEntry({
    String? id,
    required String pergunta,
    required String resposta,
    required String categoria,
    required int ordem,
  }) async {
    final reference = id == null ? _collection.doc() : _collection.doc(id);
    await reference.set({
      'pergunta': pergunta.trim(),
      'resposta': resposta.trim(),
      'categoria': categoria,
      'ordem': ordem,
      'atualizadoEm': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteEntry(String id) => _collection.doc(id).delete();

  Future<void> reorder(List<FaqEntry> entries) async {
    final batch = _firestore.batch();
    for (var index = 0; index < entries.length; index++) {
      batch.update(_collection.doc(entries[index].id), {'ordem': index});
    }
    await batch.commit();
  }

  Future<void> seedInitialFaq() async {
    final existing = await _collection.limit(1).get();
    if (existing.docs.isNotEmpty) return;

    final batch = _firestore.batch();
    for (final seed in initialFaq) {
      final reference = _collection.doc();
      batch.set(reference, {
        'pergunta': seed.pergunta,
        'resposta': seed.resposta,
        'categoria': seed.categoria,
        'ordem': seed.ordem,
        'atualizadoEm': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
  }

  List<FaqEntry> _sorted(Iterable<FaqEntry> items) {
    final result = items.toList();
    result.sort((a, b) {
      final category = a.categoria.compareTo(b.categoria);
      return category != 0 ? category : a.ordem.compareTo(b.ordem);
    });
    return result;
  }

  static String normalizeText(String value) => value
      .toLowerCase()
      .replaceAll(RegExp('[áàâãä]'), 'a')
      .replaceAll(RegExp('[éèêë]'), 'e')
      .replaceAll(RegExp('[íìîï]'), 'i')
      .replaceAll(RegExp('[óòôõö]'), 'o')
      .replaceAll(RegExp('[úùûü]'), 'u')
      .replaceAll('ç', 'c')
      .replaceAll(RegExp(r'[^a-z0-9 ]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

const faqCategories = [
  'Matrícula e documentos',
  'Calendário acadêmico',
  'Horários e salas',
  'Cursos e turmas',
  'Biblioteca',
  'Assistência estudantil e auxílios',
  'Notas, frequência e recuperação',
  'Contatos e setores',
  'Uso do NexIFPI',
];

final initialFaq = <FaqEntry>[
  FaqEntry(
    id: '',
    pergunta: 'Como faço matrícula no IFPI?',
    resposta:
        'A matrícula deve ser realizada dentro do período e pelo canal indicados no edital do processo seletivo. Consulte o edital vigente em [CONFIRMAR: endereço oficial do edital] e siga as instruções de cadastro, envio de documentos e confirmação. Período de matrícula: [CONFIRMAR: datas e horários]. Canal de atendimento para dúvidas: [CONFIRMAR: setor e contato].',
    categoria: 'Matrícula e documentos',
    ordem: 0,
    atualizadoEm: DateTime(2000),
  ),
  FaqEntry(
    id: '',
    pergunta: 'Quais documentos são exigidos para matrícula?',
    resposta:
        'A relação válida é a que consta no edital para o curso e a modalidade de ingresso. Confira a versão atual em [CONFIRMAR: endereço oficial do edital]. Documentos exigidos: [CONFIRMAR: lista oficial, incluindo formatos e necessidade de originais/cópias]. Em caso de divergência, contate [CONFIRMAR: setor responsável e contato].',
    categoria: 'Matrícula e documentos',
    ordem: 1,
    atualizadoEm: DateTime(2000),
  ),
  FaqEntry(
    id: '',
    pergunta: 'Onde consulto o calendário acadêmico?',
    resposta:
        'Consulte o calendário acadêmico oficial do campus e do período letivo correspondente em [CONFIRMAR: endereço ou sistema oficial]. Verifique nele as datas de início e fim das aulas, matrícula, avaliações, feriados e períodos de recesso. Calendário vigente: [CONFIRMAR: ano/período e link].',
    categoria: 'Calendário acadêmico',
    ordem: 0,
    atualizadoEm: DateTime(2000),
  ),
  FaqEntry(
    id: '',
    pergunta: 'Quando começam as aulas?',
    resposta:
        'A data de início pode variar conforme o campus, o curso e o período letivo. Consulte o calendário acadêmico vigente em [CONFIRMAR: link oficial] ou confirme com [CONFIRMAR: setor responsável e contato]. Data de início do período consultado: [CONFIRMAR: data oficial].',
    categoria: 'Calendário acadêmico',
    ordem: 1,
    atualizadoEm: DateTime(2000),
  ),
  FaqEntry(
    id: '',
    pergunta: 'Como consulto horários de aulas e salas?',
    resposta:
        'Abra a área “Horários” do NexIFPI e filtre por curso, série e sala, ou pesquise pelo nome da turma. Se souber, informe esses dados ao assistente, por exemplo: “horário do 3 Informática sala 01”. Os arquivos publicados correspondem aos registros disponíveis no sistema; em caso de dúvida sobre uma alteração recente, confirme com [CONFIRMAR: setor responsável e contato].',
    categoria: 'Horários e salas',
    ordem: 0,
    atualizadoEm: DateTime(2000),
  ),
  FaqEntry(
    id: '',
    pergunta: 'Onde confirmo minha sala de aula?',
    resposta:
        'Consulte o PDF de horários da sua turma na área “Horários” do NexIFPI. Se o documento não estiver disponível ou houver divergência, confirme a sala com [CONFIRMAR: setor responsável, campus e contato].',
    categoria: 'Horários e salas',
    ordem: 1,
    atualizadoEm: DateTime(2000),
  ),
  FaqEntry(
    id: '',
    pergunta: 'Quais cursos são oferecidos pelo IFPI?',
    resposta:
        'A oferta depende do campus, da modalidade e do processo seletivo. Consulte a relação oficial em [CONFIRMAR: catálogo ou página oficial de cursos], selecionando o campus de interesse. Campi e cursos com oferta vigente: [CONFIRMAR: lista oficial atualizada].',
    categoria: 'Cursos e turmas',
    ordem: 0,
    atualizadoEm: DateTime(2000),
  ),
  FaqEntry(
    id: '',
    pergunta: 'Como descubro minha turma?',
    resposta:
        'A turma e a matrícula devem ser conferidas no canal oficial do estudante: [CONFIRMAR: portal/sistema oficial]. Caso a informação não apareça, procure [CONFIRMAR: setor responsável do campus e contato], informando seu curso e período sem compartilhar senha.',
    categoria: 'Cursos e turmas',
    ordem: 1,
    atualizadoEm: DateTime(2000),
  ),
  FaqEntry(
    id: '',
    pergunta: 'Como faço empréstimo de livros na biblioteca?',
    resposta:
        'Consulte as condições de cadastro e empréstimo da biblioteca do seu campus em [CONFIRMAR: regulamento ou catálogo oficial]. Prazo, limite de itens e documentos necessários: [CONFIRMAR: regras vigentes]. Para atendimento, use [CONFIRMAR: endereço, horário e contato da biblioteca].',
    categoria: 'Biblioteca',
    ordem: 0,
    atualizadoEm: DateTime(2000),
  ),
  FaqEntry(
    id: '',
    pergunta: 'Como renovo ou reservo um livro?',
    resposta:
        'A renovação e a reserva devem ser feitas pelo sistema indicado pela biblioteca, quando disponíveis. Acesse [CONFIRMAR: link do catálogo/sistema] e consulte as regras de prazo, pendências e quantidade de renovações em [CONFIRMAR: regulamento oficial]. Suporte: [CONFIRMAR: contato da biblioteca].',
    categoria: 'Biblioteca',
    ordem: 1,
    atualizadoEm: DateTime(2000),
  ),
  FaqEntry(
    id: '',
    pergunta: 'Quais auxílios estudantis estão disponíveis?',
    resposta:
        'Os auxílios, critérios e vagas dependem dos editais vigentes. Consulte [CONFIRMAR: página oficial de assistência estudantil] e leia os requisitos, documentos, etapas e prazos do edital. Auxílios atualmente ofertados: [CONFIRMAR: lista oficial]. Atendimento: [CONFIRMAR: setor e contato].',
    categoria: 'Assistência estudantil e auxílios',
    ordem: 0,
    atualizadoEm: DateTime(2000),
  ),
  FaqEntry(
    id: '',
    pergunta: 'Como me inscrevo em um auxílio estudantil?',
    resposta:
        'Siga exclusivamente as etapas do edital vigente: [CONFIRMAR: link oficial]. Período de inscrição: [CONFIRMAR: datas]. Documentos e critérios: [CONFIRMAR: lista e requisitos oficiais]. Para orientação, contate [CONFIRMAR: setor responsável e contato].',
    categoria: 'Assistência estudantil e auxílios',
    ordem: 1,
    atualizadoEm: DateTime(2000),
  ),
  FaqEntry(
    id: '',
    pergunta: 'Onde consulto minhas notas e frequência?',
    resposta:
        'Consulte notas e frequência no sistema oficial do estudante: [CONFIRMAR: nome e endereço do sistema]. Se não conseguir acessar, procure [CONFIRMAR: setor de registro acadêmico e contato]. Não informe sua senha pelo chat.',
    categoria: 'Notas, frequência e recuperação',
    ordem: 0,
    atualizadoEm: DateTime(2000),
  ),
  FaqEntry(
    id: '',
    pergunta: 'Como funciona recuperação ou revisão de nota?',
    resposta:
        'As regras, prazos e procedimentos devem ser confirmados no regulamento acadêmico vigente e com o docente ou setor responsável. Regulamento: [CONFIRMAR: link oficial]. Prazo para solicitar revisão: [CONFIRMAR: regra e prazo]. Contato: [CONFIRMAR: setor responsável].',
    categoria: 'Notas, frequência e recuperação',
    ordem: 1,
    atualizadoEm: DateTime(2000),
  ),
  FaqEntry(
    id: '',
    pergunta: 'Como encontro o contato de um setor do IFPI?',
    resposta:
        'Consulte a lista oficial de setores e contatos em [CONFIRMAR: link institucional]. Para encaminhar sua solicitação, informe o campus, o assunto e seus dados acadêmicos necessários, sem enviar senhas. Diretório por campus: [CONFIRMAR: página ou lista oficial atualizada].',
    categoria: 'Contatos e setores',
    ordem: 0,
    atualizadoEm: DateTime(2000),
  ),
  FaqEntry(
    id: '',
    pergunta: 'Como entro em contato com o Departamento de Pessoal?',
    resposta:
        'Use o canal oficial do Departamento de Pessoal em [CONFIRMAR: e-mail, telefone ou sistema oficial]. Horário de atendimento: [CONFIRMAR: dias e horários]. Ao solicitar atendimento, descreva o assunto e não inclua senhas ou dados pessoais desnecessários.',
    categoria: 'Contatos e setores',
    ordem: 1,
    atualizadoEm: DateTime(2000),
  ),
  FaqEntry(
    id: '',
    pergunta: 'Como faço uma pergunta ao NexIFPI?',
    resposta:
        'Escreva sua dúvida no campo de mensagem e envie. Para localizar um horário, informe série, curso e sala; para outras orientações, descreva o assunto com o máximo de contexto necessário. O NexIFPI apresenta informações cadastradas no FAQ e documentos publicados. Se não encontrar a resposta, confirme com o setor responsável.',
    categoria: 'Uso do NexIFPI',
    ordem: 0,
    atualizadoEm: DateTime(2000),
  ),
  FaqEntry(
    id: '',
    pergunta: 'O NexIFPI substitui os canais oficiais do IFPI?',
    resposta:
        'Não. O NexIFPI é um assistente para facilitar a consulta das informações publicadas no sistema. Editais, calendários, prazos, notas e decisões oficiais devem ser confirmados nos canais institucionais. Se encontrar informação ausente ou desatualizada, contate [CONFIRMAR: canal para reportar correções].',
    categoria: 'Uso do NexIFPI',
    ordem: 1,
    atualizadoEm: DateTime(2000),
  ),
];
