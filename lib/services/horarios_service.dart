import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/horario_pdf.dart';
import 'firestore_client.dart';

class HorariosService {
  HorariosService({FirebaseFirestore? firestore})
    : _firestoreOverride = firestore;

  final FirebaseFirestore? _firestoreOverride;

  FirebaseFirestore get _firestore =>
      _firestoreOverride ?? createNexifpiFirestoreClient();

  CollectionReference<Map<String, dynamic>> get _collection =>
      _firestore.collection('horarios');

  Stream<List<HorarioPdf>> watchHorarios() => _collection.snapshots().map(
    (snapshot) => _sorted(snapshot.docs.map(HorarioPdf.fromDocument)),
  );

  Future<List<HorarioPdf>> getHorarios() async {
    final snapshot = await _collection.get();
    return _sorted(snapshot.docs.map(HorarioPdf.fromDocument));
  }

  Future<HorarioPdf?> getHorario(String id) async {
    final snapshot = await _collection.doc(id).get();
    return snapshot.exists ? HorarioPdf.fromDocument(snapshot) : null;
  }

  Future<HorarioPdf?> getHorarioFor({
    required int? serie,
    required int? periodo,
    required String curso,
    required String sala,
    required String anoLetivo,
  }) async {
    if (!HorarioPdf.isValidClassIdentifier(serie: serie, periodo: periodo)) {
      throw const InvalidHorarioClassException();
    }
    final id = HorarioPdf.documentId(
      serie: serie,
      periodo: periodo,
      curso: curso,
      sala: sala,
      anoLetivo: anoLetivo,
    );
    final directMatch = await getHorario(id);
    if (directMatch != null) return directMatch;

    final normalizedCourse = HorarioPdf.cursoSlug(curso);
    final snapshot = await _collection.get();
    for (final document in snapshot.docs) {
      final data = document.data();
      final storedPeriod = data['anoLetivo'];
      final normalizedPeriod = switch (storedPeriod) {
        String value => value,
        num value when value.isFinite => value.toString(),
        _ => null,
      };
      if (data['serie'] == serie &&
          data['periodo'] == periodo &&
          HorarioPdf.readRoom(data['sala']) == sala.padLeft(2, '0') &&
          normalizedPeriod == anoLetivo &&
          data['curso'] is String &&
          HorarioPdf.cursoSlug(data['curso'] as String) == normalizedCourse) {
        return HorarioPdf.fromDocument(document);
      }
    }
    return null;
  }

  Future<HorarioSearchResult> findForQuestion(String question) async {
    final normalizedQuestion = _normalize(question);
    final isRequest = RegExp(
      r'\b(horario|horarios|aula|aulas|sala|turma)\b',
    ).hasMatch(normalizedQuestion);
    if (!isRequest) {
      return const HorarioSearchResult(
        isHorarioRequest: false,
        match: null,
        available: [],
      );
    }

    final records = await getHorarios();
    final periodMatch = RegExp(
      r'\b(\d+)\s*periodo\b',
    ).firstMatch(normalizedQuestion);
    final seriesMatch = periodMatch == null
        ? RegExp(r'\b([1-3])(?:o|a)?\b').firstMatch(normalizedQuestion)
        : null;
    final roomMatch = RegExp(
      r'\bsala\s*0?(\d{1,2})\b',
    ).firstMatch(normalizedQuestion);
    final classMatch = periodMatch ?? seriesMatch;
    final course = classMatch == null || roomMatch == null
        ? ''
        : normalizedQuestion
              .substring(classMatch.end, roomMatch.start)
              .trim()
              .replaceFirst(
                RegExp(r'^(?:(?:do|da|de|curso|turma|serie|periodo)\s+)+'),
                '',
              )
              .trim();

    final candidates = records.where((record) {
      if (seriesMatch != null &&
          record.serie != int.parse(seriesMatch.group(1)!)) {
        return false;
      }
      if (periodMatch != null &&
          record.periodo != int.parse(periodMatch.group(1)!)) {
        return false;
      }
      if (roomMatch != null &&
          record.sala != roomMatch.group(1)!.padLeft(2, '0')) {
        return false;
      }
      if (course.isNotEmpty &&
          !_normalize(record.curso).contains(course) &&
          !course.contains(_normalize(record.curso))) {
        return false;
      }
      return true;
    }).toList();

    return HorarioSearchResult(
      isHorarioRequest: true,
      match: candidates.length == 1 ? candidates.single : null,
      available: records.take(5).toList(),
    );
  }

  Future<void> saveHorario({
    required int? serie,
    required int? periodo,
    required String curso,
    required String sala,
    required String anoLetivo,
    required String nomeArquivo,
    required String url,
    required String atualizadoPor,
    required bool substituir,
    String? existingId,
  }) async {
    if (!HorarioPdf.isValidClassIdentifier(serie: serie, periodo: periodo)) {
      throw const InvalidHorarioClassException();
    }
    final academicPeriod = anoLetivo.trim();
    if (!HorarioPdf.isValidAcademicPeriod(academicPeriod)) {
      throw const InvalidAcademicPeriodException();
    }

    final normalizedUrl = url.trim();
    if (!HorarioPdf.isValidDriveShareUrl(normalizedUrl)) {
      throw const InvalidHorarioUrlException();
    }

    final id = HorarioPdf.documentId(
      serie: serie,
      periodo: periodo,
      curso: curso,
      sala: sala,
      anoLetivo: academicPeriod,
    );
    final existing = await getHorarioFor(
      serie: serie,
      periodo: periodo,
      curso: curso,
      sala: sala,
      anoLetivo: academicPeriod,
    );
    if (existing != null && existing.id != existingId && !substituir) {
      throw const HorarioAlreadyExistsException();
    }

    final data = <String, Object?>{
      if (serie != null) 'serie': serie,
      if (periodo != null) 'periodo': periodo,
      'curso': curso,
      'sala': sala,
      'anoLetivo': academicPeriod,
      'nomeArquivo': nomeArquivo,
      'url': normalizedUrl,
      'atualizadoEm': FieldValue.serverTimestamp(),
      'atualizadoPor': atualizadoPor,
    };
    if (existing != null && existing.id != existingId && existingId != null) {
      final batch = _firestore.batch();
      batch.set(_collection.doc(existing.id), data);
      batch.delete(_collection.doc(existingId));
      await batch.commit();
      return;
    }
    await _collection.doc(existing?.id ?? existingId ?? id).set(data);
  }

  Future<void> deleteHorario(HorarioPdf horario) =>
      _collection.doc(horario.id).delete();

  List<HorarioPdf> _sorted(Iterable<HorarioPdf> items) {
    final result = items.toList();
    result.sort((a, b) {
      final course = a.curso.compareTo(b.curso);
      if (course != 0) return course;
      final type = (a.serie == null ? 1 : 0).compareTo(b.serie == null ? 1 : 0);
      if (type != 0) return type;
      final level = (a.serie ?? a.periodo!).compareTo(b.serie ?? b.periodo!);
      return level != 0 ? level : a.sala.compareTo(b.sala);
    });
    return result;
  }

  String _normalize(String value) => value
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

class HorarioAlreadyExistsException implements Exception {
  const HorarioAlreadyExistsException();
}

class InvalidHorarioUrlException implements Exception {
  const InvalidHorarioUrlException();
}

class InvalidAcademicPeriodException implements Exception {
  const InvalidAcademicPeriodException();
}

class InvalidHorarioClassException implements Exception {
  const InvalidHorarioClassException();
}
