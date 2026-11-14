import 'package:cloud_firestore/cloud_firestore.dart';

class HorarioPdf {
  const HorarioPdf({
    required this.id,
    required this.serie,
    required this.periodo,
    required this.curso,
    required this.sala,
    required this.anoLetivo,
    required this.nomeArquivo,
    required this.url,
    required this.atualizadoEm,
    required this.atualizadoPor,
  });

  final String id;
  final int? serie;
  final int? periodo;
  final String curso;
  final String sala;
  final String anoLetivo;
  final String nomeArquivo;
  final String url;
  final DateTime atualizadoEm;
  final String atualizadoPor;

  String get turmaLabel {
    final turma = serie == null
        ? '$periodoº período de $curso'
        : '$serieº $curso';
    return '$turma • Sala $sala';
  }

  static String cursoSlug(String value) => value
      .trim()
      .toLowerCase()
      .replaceAll(RegExp('[áàâãä]'), 'a')
      .replaceAll(RegExp('[éèêë]'), 'e')
      .replaceAll(RegExp('[íìîï]'), 'i')
      .replaceAll(RegExp('[óòôõö]'), 'o')
      .replaceAll(RegExp('[úùûü]'), 'u')
      .replaceAll('ç', 'c')
      .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
      .replaceAll(RegExp(r'^-+|-+$'), '');

  static String fileNameFor({
    int? serie,
    int? periodo,
    required String curso,
    required String sala,
  }) =>
      '${_classIdentifier(serie: serie, periodo: periodo)}-${cursoSlug(curso)}-Sala-${sala.padLeft(2, '0')}.pdf';

  static final fileNamePattern = RegExp(
    r'^([1-3]|Periodo-([1-9]\d*))-([A-Za-z0-9]+(?:-[A-Za-z0-9]+)*)-Sala-(\d{2})\.pdf$',
  );

  static final academicPeriodPattern = RegExp(r'^\d{4}\.[12]$');

  static bool isValidAcademicPeriod(String value) =>
      academicPeriodPattern.hasMatch(value.trim());

  static bool isValidClassIdentifier({int? serie, int? periodo}) =>
      (serie != null && periodo == null && serie >= 1 && serie <= 3) ||
      (serie == null && periodo != null && periodo >= 1);

  static String _classIdentifier({int? serie, int? periodo}) {
    if (!isValidClassIdentifier(serie: serie, periodo: periodo)) {
      throw ArgumentError('Informe uma série ou um período de curso válido.');
    }
    return serie == null ? 'Periodo-$periodo' : '$serie';
  }

  static String readAcademicPeriod(Object? value) {
    if (value is String) return value;
    if (value is num && value.isFinite) return value.toString();
    throw FormatException('Tipo inválido para anoLetivo: ${value.runtimeType}');
  }

  static String readRoom(Object? value) {
    if (value is int && value >= 0 && value <= 99) {
      return value.toString().padLeft(2, '0');
    }
    if (value is String) {
      final room = value.trim();
      if (RegExp(r'^\d{1,2}$').hasMatch(room)) return room.padLeft(2, '0');
    }
    throw FormatException('Tipo inválido para sala: ${value.runtimeType}');
  }

  static bool isValidDriveShareUrl(String value) {
    final uri = Uri.tryParse(value.trim());
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host != 'drive.google.com' ||
        uri.userInfo.isNotEmpty) {
      return false;
    }

    final pathSegments = uri.pathSegments;
    final hasSharedFilePath =
        pathSegments.length >= 3 &&
        pathSegments[0] == 'file' &&
        pathSegments[1] == 'd' &&
        _isDriveFileId(pathSegments[2]);
    final hasSharedFileQuery =
        (uri.path == '/open' || uri.path == '/uc') &&
        _isDriveFileId(uri.queryParameters['id'] ?? '');
    return hasSharedFilePath || hasSharedFileQuery;
  }

  static bool _isDriveFileId(String value) =>
      RegExp(r'^[A-Za-z0-9_-]+$').hasMatch(value);

  static ({int? serie, int? periodo, String curso, String sala})? parseFileName(
    String fileName,
  ) {
    final match = fileNamePattern.firstMatch(fileName);
    if (match == null) return null;
    final isPeriod = match.group(2) != null;
    return (
      serie: isPeriod ? null : int.parse(match.group(1)!),
      periodo: isPeriod ? int.parse(match.group(2)!) : null,
      curso: match.group(3)!,
      sala: match.group(4)!,
    );
  }

  static String documentId({
    int? serie,
    int? periodo,
    required String curso,
    required String sala,
    required String anoLetivo,
  }) {
    if (!isValidClassIdentifier(serie: serie, periodo: periodo)) {
      throw ArgumentError('Informe uma série ou um período de curso válido.');
    }
    final classIdentifier = serie == null ? 'periodo$periodo' : '$serie';
    return '${anoLetivo.trim()}_${classIdentifier}_${cursoSlug(curso)}_sala${sala.padLeft(2, '0')}';
  }

  factory HorarioPdf.fromDocument(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data()!;
    final serie = data['serie'] as int?;
    final periodo = data['periodo'] as int?;
    if (!isValidClassIdentifier(serie: serie, periodo: periodo)) {
      throw const FormatException(
        'Informe uma série ou um período de curso válido no documento.',
      );
    }
    final timestamp = data['atualizadoEm'];
    return HorarioPdf(
      id: document.id,
      serie: serie,
      periodo: periodo,
      curso: data['curso'] as String,
      sala: readRoom(data['sala']),
      anoLetivo: readAcademicPeriod(data['anoLetivo']),
      nomeArquivo: data['nomeArquivo'] as String,
      url: data['url'] as String,
      atualizadoEm: timestamp is Timestamp
          ? timestamp.toDate()
          : DateTime.fromMillisecondsSinceEpoch(0),
      atualizadoPor: data['atualizadoPor'] as String? ?? '',
    );
  }
}

class HorarioSearchResult {
  const HorarioSearchResult({
    required this.isHorarioRequest,
    required this.match,
    required this.available,
  });

  final bool isHorarioRequest;
  final HorarioPdf? match;
  final List<HorarioPdf> available;
}
