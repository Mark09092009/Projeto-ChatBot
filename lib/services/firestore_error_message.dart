import 'package:cloud_firestore/cloud_firestore.dart';

import 'firestore_client.dart';

String firestoreReadErrorMessage(Object error, String resource) {
  if (error is FirebaseException) {
    return switch (error.code) {
      'permission-denied' =>
        'O Firestore negou a leitura de $resource. Verifique se as regras foram publicadas para o banco "$nexifpiFirestoreDatabaseId".',
      'unavailable' || 'deadline-exceeded' || 'network-request-failed' =>
        'Sem conexão com o Firestore ao carregar $resource. Verifique a internet e tente novamente.',
      'not-found' =>
        'O banco Firestore configurado não foi encontrado. Confirme o ID "$nexifpiFirestoreDatabaseId".',
      _ => 'Não foi possível carregar $resource (erro ${error.code}).',
    };
  }
  if (error is FormatException || error is TypeError) {
    return 'Há um registro de $resource com formato inválido. Verifique os dados no Firestore.';
  }
  return 'Não foi possível carregar $resource. Tente novamente.';
}
