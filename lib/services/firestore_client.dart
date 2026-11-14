import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';

const nexifpiFirestoreDatabaseId = 'default';

FirebaseFirestore createNexifpiFirestoreClient() =>
    FirebaseFirestore.instanceFor(
      app: Firebase.app(),
      databaseId: nexifpiFirestoreDatabaseId,
    );
