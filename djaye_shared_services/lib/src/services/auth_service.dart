import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:google_sign_in/google_sign_in.dart';

class Auth {
  final FirebaseAuth _firebaseAuth = FirebaseAuth.instance;
  final FirebaseFirestore firestore = FirebaseFirestore.instance;
  final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;

  User? get currentUser => _firebaseAuth.currentUser;
  Stream<User?> get authStateChange => _firebaseAuth.authStateChanges();

  Future<void> createUserWithEmailAndPassword({
  required String nom,
  required String prenom,
  required String email,
  required String password,
  required String role,
  String? pseudo,
  String? photo = '',
  String? phone = '',
  String? location = '',
  String? website = '',
  double solde = 0,
}) async {
  try {
    if (nom.isEmpty || nom.length < 2) {
      throw FirebaseAuthException(
        code: 'invalid-name',
        message: 'Le nom doit contenir au moins 2 caractères',
      );
    }

    if (prenom.isEmpty || prenom.length < 2) {
      throw FirebaseAuthException(
        code: 'invalid-surname',
        message: 'Le prénom doit contenir au moins 2 caractères',
      );
    }

    if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(email)) {
      throw FirebaseAuthException(
        code: 'invalid-email',
        message: 'Adresse email invalide',
      );
    }

    if (password.length < 6) {
      throw FirebaseAuthException(
        code: 'weak-password',
        message: 'Le mot de passe doit contenir au moins 6 caractères',
      );
    }

    if (role == 'client') {
      if (pseudo == null || pseudo.isEmpty) {
        throw FirebaseAuthException(
          code: 'missing-pseudo',
          message: 'Le pseudo est obligatoire pour le rôle client',
        );
      }

      if (pseudo.length < 3) {
        throw FirebaseAuthException(
          code: 'invalid-pseudo',
          message: 'Le pseudo doit contenir au moins 3 caractères',
        );
      }

      if (!RegExp(r'^[a-zA-Z0-9_]+$').hasMatch(pseudo)) {
        throw FirebaseAuthException(
          code: 'invalid-pseudo-chars',
          message: 'Le pseudo ne peut contenir que des lettres, chiffres et _',
        );
      }

      final exists = await isPseudoTaken(pseudo);
      if (exists) {
        throw FirebaseAuthException(
          code: 'pseudo-taken',
          message: 'Ce pseudo est déjà utilisé',
        );
      }
    }

    // Validation du téléphone si fourni
    if (phone != null && phone.isNotEmpty && !RegExp(r'^[0-9]{9,15}$').hasMatch(phone)) {
      throw FirebaseAuthException(
        code: 'invalid-phone',
        message: 'Numéro de téléphone invalide',
      );
    }

    UserCredential userCredential =
        await _firebaseAuth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );

    if (userCredential.user != null) {
      final userData = {
        'nom': nom,
        'prenom': prenom,
        'email': email,
        'photo': photo,
        'role': role,
        'phone': phone,
        'location': location,
        'website': website,
        'solde':solde,
        'timestamp': Timestamp.now(),
        if (pseudo != null && pseudo.isNotEmpty) 'pseudo': pseudo, 
      };

      await firestore
          .collection('users')
          .doc(userCredential.user!.uid)
          .set(userData);

      await saveFCMToken(userCredential.user!.uid);
    }
  } on FirebaseAuthException catch (e) {
    print("Erreur d'authentification: ${e.message}");
    rethrow;
  } catch (e) {
    print("Erreur lors de la création de l'utilisateur: $e");
    throw FirebaseAuthException(
      code: 'registration-failed',
      message: 'Échec de l\'inscription. Veuillez réessayer.',
    );
  }
}

  Future<void> signinWithEmailAndPassword(String email, String password) async {
    try {
      UserCredential userCredential =
          await _firebaseAuth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      if (userCredential.user != null) {
        await saveFCMToken(userCredential.user!.uid);
      }
    } on FirebaseAuthException catch (e) {
      print("Erreur de connexion: ${e.message}");
      rethrow;
    } catch (e) {
      print("Erreur inattendue: $e");
      rethrow;
    }
  }

  Future<void> signInWithGoogle({required String role, String? pseudo}) async {
    try {
      final GoogleSignInAccount? googleUser = await GoogleSignIn().signIn();
      if (googleUser == null) return;

      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;
      final AuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final UserCredential result =
          await _firebaseAuth.signInWithCredential(credential);
      final User? user = result.user;

      if (user != null) {
        if (result.additionalUserInfo?.isNewUser == true) {
          if (role == 'client') {
            if (pseudo == null || pseudo.isEmpty) {
              throw Exception("Le pseudo est obligatoire pour le rôle client.");
            }

            final exists = await isPseudoTaken(pseudo);
            if (exists) {
              throw Exception("Ce pseudo est déjà utilisé.");
            }
          }

          await _addGoogleUser(
            userID: user.uid,
            email: googleUser.email,
            firstName:
                googleUser.displayName?.split(' ').first ?? 'Utilisateur',
            lastName:
                googleUser.displayName?.split(' ').skip(1).join(' ') ?? '',
            avatar: googleUser.photoUrl ?? '',
            role: role,
            pseudo: pseudo,
          );
        }

        await Future.delayed(const Duration(seconds: 2));
        await saveFCMToken(user.uid);
      }
    } on FirebaseAuthException catch (e) {
      print('Erreur Firebase: ${e.code} - ${e.message}');
      rethrow;
    } catch (e) {
      print('Erreur inattendue: $e');
      rethrow;
    }
  }

  Future<void> _addGoogleUser({
    required String userID,
    required String firstName,
    required String lastName,
    required String email,
    required String avatar,
    required String role,
    String? pseudo = '',
    String? phone = '',
    String? location = '',
    String? website = '',
    double solde = 0,
  }) async {
    try {
      await firestore.collection('users').doc(userID).set({
        'nom': firstName.isNotEmpty ? firstName : 'Non spécifié',
        'prenom': lastName.isNotEmpty ? lastName : 'Non spécifié',
        'email': email.isNotEmpty ? email : 'Non disponible',
        'photo': avatar.isNotEmpty ? avatar : '',
        'role': role,
        'pseudo': pseudo,
        'phone': phone,
        'location': location,
        'website': website,
        'solde':solde,
        'timestamp': Timestamp.now(),
      });

      await saveFCMToken(userID);
    } catch (e) {
      print('Erreur lors de l\'ajout de l\'utilisateur Google: $e');
    }
  }

  Future<void> logout() async {
    try {
      if (currentUser != null) {
        await removeFCMToken(currentUser!.uid);
      }
      await _firebaseAuth.signOut();
      await GoogleSignIn().signOut();
    } catch (e) {
      print("Erreur lors de la déconnexion: $e");
    }
  }

  Future<void> removeFCMToken(String userId) async {
    try {
      await firestore
          .collection('users')
          .doc(userId)
          .update({'fcmToken': FieldValue.delete()});
      print("Token supprimé pour $userId");
    } catch (e) {
      print("Erreur suppression FCM Token: $e");
    }
  }

  Future<void> saveFCMToken(String userId) async {
    try {
      await _firebaseMessaging.requestPermission();
      String? newToken = await _firebaseMessaging.getToken();

      DocumentSnapshot userDoc =
          await firestore.collection('users').doc(userId).get();
      String? oldToken = userDoc.exists
          ? (userDoc.data() as Map<String, dynamic>)['fcmToken']
          : null;

      if (oldToken != newToken) {
        await firestore
            .collection('users')
            .doc(userId)
            .set({'fcmToken': newToken}, SetOptions(merge: true));
        print("FCM Token mis à jour pour $userId");
      } else {
        print("FCM Token inchangé pour $userId");
      }
    } catch (e) {
      print("Erreur mise à jour FCM Token: $e");
    }
  }

  Future<void> updateAllExistingUsers() async {
    final users = await firestore.collection('users').get();
    for (final doc in users.docs) {
      await saveFCMToken(doc.id);
    }
  }

  Future<String?> getUserFCMToken(String userId) async {
    try {
      DocumentSnapshot userDoc =
          await firestore.collection('users').doc(userId).get();
      if (userDoc.exists) {
        return (userDoc.data() as Map<String, dynamic>)['fcmToken'] as String?;
      }
    } catch (e) {
      print("Erreur lors de la récupération du FCM Token: $e");
    }
    return null;
  }

  Future<bool> isPseudoTaken(String pseudo) async {
    try {
      final querySnapshot = await FirebaseFirestore.instance
          .collection('users')
          .where('pseudo', isEqualTo: pseudo)
          .limit(1)
          .get();

      return querySnapshot.docs.isNotEmpty;
    } catch (e) {
      print('Erreur lors de la vérification du pseudo : $e');
      rethrow;
    }
  }

  User? getCurrentUser() {
    return _firebaseAuth.currentUser;
  }
    Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _firebaseAuth.sendPasswordResetEmail(email: email);
    } on FirebaseAuthException catch (e) {
      throw _handleFirebaseError(e);
    } catch (e) {
      throw Exception("Une erreur inattendue s'est produite");
    }
  }

  String _handleFirebaseError(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
        return "Aucun utilisateur trouvé avec cet email";
      case 'invalid-email':
        return "L'adresse email est invalide";
      case 'too-many-requests':
        return "Trop de demandes. Veuillez réessayer plus tard";
      default:
        return "Erreur lors de l'envoi de l'email: ${e.message}";
    }
  }
}

