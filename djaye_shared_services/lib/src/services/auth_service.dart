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
<<<<<<< HEAD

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
  }) async {
    try {
      if (password.length < 6) {
        throw FirebaseAuthException(
          code: 'weak-password',
          message: 'Le mot de passe doit contenir au moins 6 caractères',
        );
      }

      if (role == 'client') {
        if (pseudo == null || pseudo.isEmpty) {
          throw Exception("Le pseudo est obligatoire pour le rôle client.");
        }

        final exists = await isPseudoTaken(pseudo);
        if (exists) {
          throw Exception("Ce pseudo est déjà utilisé.");
        }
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
          'timestamp': Timestamp.now(),
          if (pseudo != null && pseudo.isNotEmpty)
            'pseudo': pseudo, 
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
      rethrow;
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
=======
  

  Future<void> createUserWithEmailAndPassword({
  required String nom, 
  required String prenom,
  required String email,
  String? photo = '',
  required String password,
  String? phone = '',
  String? location = '',
  String? website = '',
  String role = 'admin',
  double solde = 0.0,
}) async {
  try {
    if (password.length < 6) {
      throw FirebaseAuthException(
        code: 'weak-password',
        message: 'Le mot de passe doit contenir au moins 6 caractères',
      );
    }

    UserCredential userCredential = await _firebaseAuth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );

    if (userCredential.user != null) {
      await firestore.collection('users').doc(userCredential.user!.uid).set({
        'nom': nom,
        'prenom': prenom,
        'email': email,
        'photo': photo,
        'role': role,
        'phone':phone,
        'location':location,
        'website':website,
        'solde':solde,
        'timestamp': Timestamp.now(),
      });

      await saveFCMToken(userCredential.user!.uid);
    }
  } on FirebaseAuthException catch (e) {
    String errorMessage = FirebaseAuthException(code: e.code).message ?? 'Erreur inconnue';
    print("Erreur d'authentification: $errorMessage");
    rethrow;
  } catch (e) {
    print("Erreur lors de la création de l'utilisateur: $e");
    rethrow;
  }
}

 Future<void> signinWithEmailAndPassword(String email, String password) async {
  try {
    UserCredential userCredential = await _firebaseAuth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );

    if (userCredential.user != null) {
      await saveFCMToken(userCredential.user!.uid);
    }
  } on FirebaseAuthException catch (e) {
    String errorMessage = FirebaseAuthException(code: e.code).message ?? 'Erreur inconnue';
    print("Erreur de connexion: $errorMessage");
    rethrow;
  } catch (e) {
    print("Erreur inattendue: $e");
    rethrow;
  }
}
  Future<void> signInWithGoogle() async {
  try {
    final GoogleSignInAccount? googleUser = await GoogleSignIn().signIn();
    if (googleUser == null) return;

    final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
    final AuthCredential credential = GoogleAuthProvider.credential(
      accessToken: googleAuth.accessToken,
      idToken: googleAuth.idToken,
    );

    final UserCredential result = await _firebaseAuth.signInWithCredential(credential);
    final User? user = result.user;

    if (user != null) {
      if (result.additionalUserInfo?.isNewUser == true) {
        await _addGoogleUser(
          userID: user.uid,
          email: googleUser.email,
          firstName: googleUser.displayName?.split(' ').first ?? 'Utilisateur',
          lastName: googleUser.displayName?.split(' ').skip(1).join(' ') ?? '',
          avatar: googleUser.photoUrl ?? '',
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
>>>>>>> origin/admin-plus

  Future<void> _addGoogleUser({
    required String userID,
    required String firstName,
    required String lastName,
    required String email,
    required String avatar,
<<<<<<< HEAD
    required String role,
    String? pseudo = '',
    String? phone = '',
    String? location = '',
    String? website = '',
=======
    String? phone = '',
  String? location = '',
  String? website = '',
    String role = 'admin',
    double solde = 0.0,
>>>>>>> origin/admin-plus
  }) async {
    try {
      await firestore.collection('users').doc(userID).set({
        'nom': firstName.isNotEmpty ? firstName : 'Non spécifié',
        'prenom': lastName.isNotEmpty ? lastName : 'Non spécifié',
        'email': email.isNotEmpty ? email : 'Non disponible',
        'photo': avatar.isNotEmpty ? avatar : '',
        'role': role,
<<<<<<< HEAD
        'pseudo': pseudo,
        'phone': phone,
        'location': location,
        'website': website,
=======
        'phone':phone,
        'location':location,
        'website':website,
        'solde':solde,
>>>>>>> origin/admin-plus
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
<<<<<<< HEAD
      await GoogleSignIn().signOut();
=======
      await GoogleSignIn().signOut(); 
>>>>>>> origin/admin-plus
    } catch (e) {
      print("Erreur lors de la déconnexion: $e");
    }
  }

  Future<void> removeFCMToken(String userId) async {
    try {
<<<<<<< HEAD
      await firestore
          .collection('users')
          .doc(userId)
          .update({'fcmToken': FieldValue.delete()});
=======
      await firestore.collection('users').doc(userId).update({'fcmToken': FieldValue.delete()});
>>>>>>> origin/admin-plus
      print("Token supprimé pour $userId");
    } catch (e) {
      print("Erreur suppression FCM Token: $e");
    }
  }

  Future<void> saveFCMToken(String userId) async {
    try {
      await _firebaseMessaging.requestPermission();
      String? newToken = await _firebaseMessaging.getToken();

<<<<<<< HEAD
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
=======
      DocumentSnapshot userDoc = await firestore.collection('users').doc(userId).get();
      String? oldToken = userDoc.exists ? (userDoc.data() as Map<String, dynamic>)['fcmToken'] : null;

      if (oldToken != newToken) {
        await firestore.collection('users').doc(userId).set({'fcmToken': newToken}, SetOptions(merge: true));
>>>>>>> origin/admin-plus
        print("FCM Token mis à jour pour $userId");
      } else {
        print("⚠️ FCM Token inchangé pour $userId");
      }
<<<<<<< HEAD
    } catch (e) {
      print("Erreur mise à jour FCM Token: $e");
=======
        } catch (e) {
      print( "Erreur mise à jour FCM Token: $e");
>>>>>>> origin/admin-plus
    }
  }

  Future<void> updateAllExistingUsers() async {
    final users = await firestore.collection('users').get();
    for (final doc in users.docs) {
      await saveFCMToken(doc.id);
    }
  }

<<<<<<< HEAD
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
}
=======
  /*Future<List<Map<String, dynamic>>> getProprietairesSansCurrentUser() async {
    try {
      final currentUserId = _firebaseAuth.currentUser?.uid;
      if (currentUserId == null) return [];

      final snapshot = await firestore
          .collection('users')
          .where('role', isEqualTo: 'proprietaire')
          .get();

      return snapshot.docs
          .where((doc) => doc.id != currentUserId)
          .map((doc) {
            final data = doc.data();
            return {
              'uid': doc.id,
              'email': data['email'] ?? 'Pas d\'email',
              'nomComplet': '${data['prenom'] ?? ''} ${data['nom'] ?? ''}'.trim(),
            };
          })
          .toList();
    } catch (e) {
      print("Erreur lors de la récupération des propriétaires: $e");
      return [];
    }
  }*/
  Future<String?> getUserFCMToken(String userId) async {
  try {
    DocumentSnapshot userDoc = await firestore.collection('users').doc(userId).get();

    if (userDoc.exists) {
      return (userDoc.data() as Map<String, dynamic>)['fcmToken'] as String?;
    }
  } catch (e) {
    print(" Erreur lors de la récupération du FCM Token: $e");
  }
  return null;
}

}
>>>>>>> origin/admin-plus
