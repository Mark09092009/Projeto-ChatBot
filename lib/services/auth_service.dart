import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'firestore_client.dart';

class AdminAccessDeniedException implements Exception {
  const AdminAccessDeniedException();
}

class AuthService {
  AuthService({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _authOverride = auth,
      _firestoreOverride = firestore;

  final FirebaseAuth? _authOverride;
  final FirebaseFirestore? _firestoreOverride;

  FirebaseAuth get _auth => _authOverride ?? FirebaseAuth.instance;
  FirebaseFirestore get _firestore =>
      _firestoreOverride ?? createNexifpiFirestoreClient();

  User? get currentUser => _auth.currentUser;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  Future<void> signInAdmin(String email, String password) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = credential.user;
    if (user == null) {
      await _auth.signOut();
      throw const AdminAccessDeniedException();
    }

    try {
      if (!await isAdmin(user)) {
        await _auth.signOut();
        throw const AdminAccessDeniedException();
      }
    } on FirebaseException {
      await _auth.signOut();
      rethrow;
    }
  }

  Future<bool> isAdmin(User user) async {
    final document = await _firestore.collection('admins').doc(user.uid).get();
    final data = document.data();
    return document.exists &&
        data?['role'] == 'admin' &&
        data?['ativo'] == true;
  }

  Future<void> signOut() => _auth.signOut();

  String errorMessage(Object error) {
    if (error is AdminAccessDeniedException) {
      return 'Esta conta ainda não tem permissão de administrador.';
    }
    if (error is FirebaseAuthException) {
      return switch (error.code) {
        'invalid-credential' ||
        'wrong-password' ||
        'user-not-found' => 'E-mail ou senha incorretos.',
        'too-many-requests' =>
          'Muitas tentativas. Aguarde um pouco e tente novamente.',
        'network-request-failed' =>
          'Sem conexão. Verifique a internet e tente novamente.',
        'user-disabled' => 'Esta conta está desativada.',
        'invalid-email' => 'Informe um endereço de e-mail válido.',
        'operation-not-allowed' =>
          'O login por e-mail ainda não está ativado no Firebase.',
        _ => 'Não foi possível entrar. Tente novamente.',
      };
    }
    if (error is FirebaseException) {
      return switch (error.code) {
        'permission-denied' =>
          'Não foi possível validar sua permissão. Confira a configuração do Firebase.',
        'unavailable' || 'network-request-failed' =>
          'Sem conexão com o Firebase. Verifique a internet e tente novamente.',
        _ => 'O serviço de autenticação está indisponível. Tente novamente.',
      };
    }
    return 'Não foi possível entrar. Verifique os dados e tente novamente.';
  }
}
