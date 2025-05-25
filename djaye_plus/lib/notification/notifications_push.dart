import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:http/http.dart' as http;
import 'package:djaye_shared_services/djaye_shared_services.dart';
import 'package:googleapis_auth/auth_io.dart' as auth;

class PushNotification {
  String? fcmToken;
  final FlutterLocalNotificationsPlugin _flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

 static Future<PushNotification> initialize() async {
  final instance = PushNotification._internal();
  await instance._setup();
  return instance;
}

PushNotification._internal(); 

Future<void> _setup() async {
  await _initializeNotifications();
  await _requestPermission();
  await _getFCMToken();
  _initFirebaseListeners();
  await updateUserFCMToken();
}

  //Initialisation des notifications locales
  Future<void>_initializeNotifications()  async{
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/logo');

    final InitializationSettings initializationSettings =
        InitializationSettings(android: initializationSettingsAndroid);

    _flutterLocalNotificationsPlugin.initialize(initializationSettings);
  }

  // Demande la permission pour recevoir des notifications
  Future<void>_requestPermission() async {
    FirebaseMessaging messaging = FirebaseMessaging.instance;
    NotificationSettings settings = await messaging.requestPermission(
      alert: true,
      announcement: false,
      badge: true,
      carPlay: false,
      criticalAlert: false,
      provisional: false,
      sound: true,
    );

    if (settings.authorizationStatus == AuthorizationStatus.authorized) {
      print("Permission accordée");
    } else {
      print("Permission refusée");
    }
  }

  // Récupération du token FCM
 Future<void> _getFCMToken() async {
  try {
    fcmToken = await FirebaseMessaging.instance.getToken();
    print("Token FCM : $fcmToken");
  } catch (e) {
    print("Erreur récupération FCM token: $e");
  }
}

  void _initFirebaseListeners() {
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      print(
        "Notification reçue en foreground : ${message.notification?.title}",
      );
      _showForegroundNotification(message);
    });

    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      print("Notification ouverte : ${message.data}");
      _handleNotificationClick(message);
    });

    FirebaseMessaging.instance.getInitialMessage().then((
      RemoteMessage? message,
    ) {
      if (message != null) {
        print("Notification reçue en mode terminé : ${message.data}");
        _handleNotificationClick(message);
      }
    });
  }

  // Afficher une notification locale
  void _showForegroundNotification(RemoteMessage message) {
    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
          'high_importance_channel',
          'High Importance Notifications',
          importance: Importance.max,
          priority: Priority.high,
          icon: '@drawable/logo',
        );

    const NotificationDetails platformDetails = NotificationDetails(
      android: androidDetails,
    );

    _flutterLocalNotificationsPlugin.show(
      0,
      message.notification?.title ?? "Titre inconnu",
      message.notification?.body ?? "Contenu inconnu",
      platformDetails,
    );
  }

  //Gérer le clic sur la notification
void _handleNotificationClick(RemoteMessage message) {
  if (message.data.containsKey("tripId")) {
    String logementId = message.data["tripId"];
    print("Redirection vers la page ID : $logementId");

    /*Navigator.pushNamed(
      navigatorKey.currentContext!,
      '/pages/pageNotification', 
      arguments: logementId,
    );*/
  }
}


  // Obtenir un token d'accès Firebase
  Future<String> _getAccessToken() async {
    final serviceAccountJson = jsonDecode(
      await rootBundle.loadString('assets/keys/djaye-3161c-ceeccaf0d617.json'),
    );

    List<String> scopes = [
      "https://www.googleapis.com/auth/firebase.messaging",
    ];
    final credentials = auth.ServiceAccountCredentials.fromJson(
      serviceAccountJson,
    );
    final client = await auth.clientViaServiceAccount(credentials, scopes);
    final accessCredentials = await auth
        .obtainAccessCredentialsViaServiceAccount(credentials, scopes, client);

    client.close();
    return accessCredentials.accessToken.data;
  }
  Future<void> sendNotificationWithPayload({
  required String receiverId,
  required String title,
  required String body,
  required Map<String, String> payload,
}) async {
  try {
    final token = await Auth().getUserFCMToken(receiverId);
    if (token == null || token.isEmpty) {
      await storeNotificationForLater(receiverId, title, body, payload);
      return;
    }

    final response = await http.post(
      Uri.parse('https://fcm.googleapis.com/v1/projects/djaye-3161c/messages:send'),
      headers: {
        "Content-Type": "application/json",
        "Authorization": "Bearer ${await _getAccessToken()}",
      },
      body: jsonEncode({
        "message": {
          "token": token,
          "notification": {"title": title, "body": body},
          "data": {
            ...payload,
            "click_action": "FLUTTER_NOTIFICATION_CLICK",
          },
          "android": {
            "priority": "HIGH",
            "notification": {
              "channel_id": "high_importance_channel",
              "icon": "@mipmap/logo",
            }
          },
        }
      }),
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to send FCM: ${response.body}');
    }
  } catch (e) {
    print("Erreur envoi notification: $e");
  }
}
    Future<void> updateUserFCMToken() async {
  try {
    String? userId = FirebaseAuth.instance.currentUser?.uid;
    
    String? token = await FirebaseMessaging.instance.getToken();
    
    await FirebaseFirestore.instance.collection('users').doc(userId).set({
      'fcmToken': token,
    }, SetOptions(merge: true));
    
    print("FCM Token mis à jour : $token");
  } catch (e) {
    print("Erreur lors de la mise à jour du token FCM : $e");
  }
}
  Future<void> storeNotificationForLater(
  String userId,
  String title,
  String body,
  Map<String, String> payload
) async {
  await FirebaseFirestore.instance
      .collection('pendingNotifications')
      .add({
        'userId': userId,
        'title': title,
        'body': body,
        'payload': payload,
        'createdAt': FieldValue.serverTimestamp(),
        'sent': false
      });
}
Future<void> checkPendingNotifications() async {
  String? userId = FirebaseAuth.instance.currentUser?.uid;

  QuerySnapshot pendingNotifications = await FirebaseFirestore.instance
      .collection('pendingNotifications')
      .where('userId', isEqualTo: userId)
      .where('sent', isEqualTo: false)
      .get();

  if (pendingNotifications.docs.isEmpty) {
    print("Aucune notification en attente");
    return;
  }

  for (var doc in pendingNotifications.docs) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    await showLocalNotification(
      data['title'] ?? "Sans titre",
      data['body'] ?? "Notification",
      Map<String, String>.from(data['payload'] ?? {}),
    );
    await doc.reference.update({'sent': true});
  }
}
 Future<void> showLocalNotification(
  String title,
  String body,
  Map<String, String> payload,
) async {
  const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
    'high_importance_channel',
    'High Importance Notifications', 
    importance: Importance.max,
    priority: Priority.high,
    icon: '@mipmap/logo', 
    playSound: true,
    enableVibration: true,
  );

  const NotificationDetails platformDetails = NotificationDetails(
    android: androidDetails,
  );

  await _flutterLocalNotificationsPlugin.show(
    0, 
    title,
    body,
    platformDetails,
    payload: jsonEncode(payload), 
  );

  print("Notification locale affichée: $title - $body");
} 
Future<String?> getUserFCMToken(String userId) async {
  try {
    final userDoc = await FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .get();
    
    return userDoc.data()?['fcmToken'] as String?;
  } catch (e) {
    print('Erreur récupération token: $e');
    return null;
  }
}

}