import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

abstract interface class SignupRepository {
  Future<void> createAccount({
    required String email,
    required String password,
    required String phoneNumber,
  });
}

class FirebaseSignupRepository implements SignupRepository {
  FirebaseSignupRepository({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _auth = auth ?? FirebaseAuth.instance,
      _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  @override
  Future<void> createAccount({
    required String email,
    required String password,
    required String phoneNumber,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    final user = credential.user;
    if (user == null) {
      throw const SignupProfileSaveFailure(
        'Firebase created no user account, so the profile was not saved.',
      );
    }

    try {
      await _firestore.collection('users').doc(user.uid).set({
        'email': email,
        'phoneNumber': phoneNumber,
        'authProvider': 'password',
        'createdAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (error) {
      throw SignupProfileSaveFailure(
        'The account was created, but its Firestore profile was not saved: '
        '${error.message ?? 'Firestore returned an error.'}',
      );
    }
  }
}

class SignupProfileSaveFailure implements Exception {
  const SignupProfileSaveFailure(this.message);

  final String message;
}
