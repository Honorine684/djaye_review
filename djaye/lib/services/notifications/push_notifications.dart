import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:googleapis_auth/auth_io.dart' as auth;
import 'package:http/http.dart' as http;
import 'package:djaye_shared_services/djaye_shared_services.dart';

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  
  print("Notification reçue en arrière-plan: ${message.notification?.title}");
  print("Données de la notification en arrière-plan: ${message.data}");
  

  if (Platform.isAndroid) {
    FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
        FlutterLocalNotificationsPlugin();
        
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/logo');
        
    final InitializationSettings initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
    );
    
    await flutterLocalNotificationsPlugin.initialize(initializationSettings);
    
    const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'high_importance_channel',
      'High Importance Notifications',
      channelDescription: 'This channel is used for important notifications',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
    );

    const NotificationDetails platformDetails = NotificationDetails(
      android: androidDetails,
    );

    await flutterLocalNotificationsPlugin.show(
      message.notification.hashCode,
      message.notification?.title ?? "Notification",
      message.notification?.body ?? "Vous avez reçu une notification",
      platformDetails,
      payload: jsonEncode(message.data),
    );
  }
}

const AndroidNotificationChannel channel = AndroidNotificationChannel(
  'high_importance_channel', 
  'High Importance Notifications', 
  description: 'This channel is used for important notifications.', 
  importance: Importance.high,
  enableVibration: true,
  playSound: true,
);

class PushNotification {
  String? fcmToken;
  final FlutterLocalNotificationsPlugin _flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  static Future<PushNotification> initialize() async {
    await Firebase.initializeApp();
    
    final instance = PushNotification._internal();
    await instance._setup();
    return instance;
  }

  PushNotification._internal();

  Future<void> _setup() async {
    try {
 
      FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
      
      await _initializeNotifications();
      await _requestPermission();
      await _getAndUpdateFCMToken();
      _initFirebaseListeners();
      
      await checkPendingNotifications();
      
      print("Service de notification configuré avec succès");
    } catch (e) {
      print("Erreur lors de la configuration du service de notification: $e");
    }
  }

  Future<void> _getAndUpdateFCMToken() async {
    try {
      fcmToken = await FirebaseMessaging.instance.getToken();
      print("Token FCM obtenu: $fcmToken");
      
      final user = FirebaseAuth.instance.currentUser;
      if (user != null && fcmToken != null) {
        await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .update({
            'fcmTokens': FieldValue.arrayUnion([fcmToken]),
            'lastTokenUpdate': FieldValue.serverTimestamp()
          });
        print("Token FCM mis à jour dans Firestore");
      }
      
      FirebaseMessaging.instance.onTokenRefresh.listen((newToken) {
        print("FCM Token renouvelé: $newToken");
        _updateFCMToken(newToken);
      });
    } catch (e) {
      print("Erreur récupération FCM token: $e");
    }
  }
  
  Future<void> _updateFCMToken(String newToken) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .update({
            'fcmTokens': FieldValue.arrayUnion([newToken]),
            'lastTokenUpdate': FieldValue.serverTimestamp()
          });
        print("Nouveau token FCM mis à jour: $newToken");
      }
    } catch (e) {
      print("Erreur mise à jour nouveau token FCM: $e");
    }
  }

  Future<void> _initializeNotifications() async {
    try {
      // Initialisation pour Android
      const AndroidInitializationSettings initializationSettingsAndroid =
          AndroidInitializationSettings('@mipmap/logo');
          
      // Initialisation pour iOS
      final DarwinInitializationSettings initializationSettingsIOS =
          DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
       /* onDidReceiveLocalNotification: (id, title, body, payload) async {
          // Gérer les anciennes notifications iOS (iOS < 10)
          print("Notification iOS locale reçue: $title - $body");
        },*/
      );

      final InitializationSettings initializationSettings = InitializationSettings(
        android: initializationSettingsAndroid,
        iOS: initializationSettingsIOS,
      );

      // Initialiser le plugin avec un gestionnaire de réponse
      await _flutterLocalNotificationsPlugin.initialize(
        initializationSettings,
        onDidReceiveNotificationResponse: (NotificationResponse response) {
          // Gérer le clic sur la notification
          print("Notification cliquée: ${response.payload}");
          if (response.payload != null) {
            try {
              final payloadData = jsonDecode(response.payload!);
              _handleNotificationPayload(payloadData);
            } catch (e) {
              print("Erreur lors du traitement du payload: $e");
            }
          }
        },
      );
      
      // Créer le canal de notification Android
      await _flutterLocalNotificationsPlugin
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(channel);
          
      // Configure les options de présentation pour iOS
      await FirebaseMessaging.instance.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );
      
      print("Notifications initialisées avec succès");
    } catch (e) {
      print("Erreur initialisation notifications: $e");
    }
  }

  Future<void> _requestPermission() async {
    try {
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
        print("Permissions notifications accordées");
      } else if (settings.authorizationStatus == AuthorizationStatus.provisional) {
        print("Permissions notifications provisoires accordées");
      } else {
        print("Permissions notifications refusées");
      }
      
      // Pour Android 13+ (API level 33+), demander explicitement la permission POST_NOTIFICATIONS
      if (Platform.isAndroid) {
        // utiliser un plugin comme permission_handler pour cela
        print("Sur Android, vérifiez que la permission POST_NOTIFICATIONS est accordée");
      }
    } catch (e) {
      print("Erreur demande permissions: $e");
    }
  }

  void _initFirebaseListeners() {
    try {
      // Écouter les messages en premier plan
      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        print("Notification reçue en foreground: ${message.notification?.title}");
        print("Données notification foreground: ${message.data}");
        _showForegroundNotification(message);
      });

      // Écouter les clics sur les notifications quand l'app est en arrière-plan
      FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
        print("Notification ouverte depuis l'arrière-plan: ${message.data}");
        _handleNotificationClick(message);
      });

      // Vérifier si l'application a été lancée par une notification
      FirebaseMessaging.instance.getInitialMessage().then((RemoteMessage? message) {
        if (message != null) {
          print("Application lancée depuis une notification: ${message.data}");
          _handleNotificationClick(message);
        }
      });
      
      print("Écouteurs Firebase configurés avec succès");
    } catch (e) {
      print("Erreur configuration écouteurs Firebase: $e");
    }
  }

  void _showForegroundNotification(RemoteMessage message) {
    try {
      RemoteNotification? notification = message.notification;
      AndroidNotification? android = message.notification?.android;
      
      // Si on a une notification et qu'on est sur Android
      if (notification != null) {
        _flutterLocalNotificationsPlugin.show(
          notification.hashCode,
          notification.title ?? "Notification",
          notification.body ?? "Vous avez reçu une notification",
          NotificationDetails(
            android: AndroidNotificationDetails(
              channel.id,
              channel.name,
              channelDescription: channel.description,
              icon: '@mipmap/logo',
              priority: Priority.high,
              importance: Importance.high,
              // Ajouter des paramètres supplémentaires pour être sûr
              playSound: true,
              enableVibration: true,
              fullScreenIntent: true, // Pour que la notification apparaisse même si l'écran est verrouillé
            ),
            iOS: const DarwinNotificationDetails(
              presentAlert: true,
              presentBadge: true,
              presentSound: true,
              // Ajouter des paramètres supplémentaires pour être sûr
              interruptionLevel: InterruptionLevel.active, 
            ),
          ),
          payload: jsonEncode(message.data),
        );
        print("Notification affichée en foreground");
      }
    } catch (e) {
      print("Erreur affichage notification foreground: $e");
    }
  }

  void _handleNotificationClick(RemoteMessage message) {
    try {
      final data = message.data;
      print("Traitement du clic sur notification: $data");
      _handleNotificationPayload(data);
    } catch (e) {
      print("Erreur traitement clic notification: $e");
    }
  }
  
  void _handleNotificationPayload(Map<dynamic, dynamic> data) {
    try {
      if (data.containsKey("notificationId")) {
        final notificationId = data["notificationId"];
        final type = data["type"];
        
        print("Notification traitée - ID: $notificationId, Type: $type");

        if (data.containsKey("lieuId") && data["lieuId"].toString().isNotEmpty) {
          final lieuId = data["lieuId"];
          print("Redirection vers lieu ID: $lieuId");
          // Navigator.pushNamed(..., arguments: {'type': 'lieu', 'id': lieuId});
        }
        else if (data.containsKey("eventId") && data["eventId"].toString().isNotEmpty) {
          final eventId = data["eventId"];
          print("Redirection vers événement ID: $eventId");
          // Navigator.pushNamed(..., arguments: {'type': 'event', 'id': eventId});
        }
        else if (data.containsKey("friendshipId") && data["friendshipId"].toString().isNotEmpty) {
          final friendshipId = data["friendshipId"];
          print("Redirection vers demande d'ami ID: $friendshipId");
          // Navigator.pushNamed(..., arguments: {'type': 'friendship', 'id': friendshipId});
        }
      }
    } catch (e) {
      print("Erreur traitement payload notification: $e");
    }
  }

  // Obtenir un token d'accès Firebase
  Future<String> _getAccessToken() async {
    try {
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
    } catch (e) {
      print("Erreur obtention token d'accès Firebase: $e");
      rethrow;
    }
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
        print("Pas de token pour l'utilisateur $receiverId, stockage de la notification pour plus tard");
        await storeNotificationForLater(receiverId, title, body, payload);
        return;
      }

      final cleanPayload = {
        ...payload,
        "lieuId": payload["lieuId"] ?? "",
        "eventId": payload["eventId"] ?? "",
        "friendshipId": payload["friendshipId"] ?? "",
        "click_action": "FLUTTER_NOTIFICATION_CLICK",
        // Ajouter un timestamp pour rendre chaque notification unique
        "timestamp": DateTime.now().millisecondsSinceEpoch.toString(),
      };

      final response = await http.post(
        Uri.parse('https://fcm.googleapis.com/v1/projects/djaye-3161c/messages:send'),
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer ${await _getAccessToken()}",
        },
        body: jsonEncode({
          "message": {
            "token": token,
            "notification": {
              "title": title, 
              "body": body
            },
            "data": cleanPayload,
            "android": {
              "priority": "high",
              "notification": {
                "channel_id": "high_importance_channel",
                "icon": "@mipmap/logo",
                "sound": "default",
                "priority": "high",
                "default_sound": true,
                "default_vibrate_timings": true,
                "visibility": "public",
                "notification_count": 1,
              },
              "direct_boot_ok": true,
            },
            "apns": {
              "headers": {
                "apns-priority": "10",
                "apns-push-type": "alert"
              },
              "payload": {
                "aps": {
                  "alert": {
                    "title": title,
                    "body": body
                  },
                  "sound": "default",
                  "badge": 1,
                  "content-available": 1,
                  "mutable-content": 1,
                  "category": "NEW_MESSAGE_CATEGORY"
                },
                "custom_data": cleanPayload
              }
            }
          }
        }),
      );

      if (response.statusCode == 200) {
        print("Notification envoyée avec succès à $receiverId");
      } else {
        print("Échec d'envoi FCM: ${response.statusCode} - ${response.body}");
        await storeNotificationForLater(receiverId, title, body, payload);
      }
    } catch (e) {
      print("Erreur envoi notification: $e");
      await storeNotificationForLater(receiverId, title, body, payload);
    }
  }

  Future<void> updateUserFCMToken() async {
    try {
      String? userId = FirebaseAuth.instance.currentUser?.uid;
      
      String? token = await FirebaseMessaging.instance.getToken();
      
      if (userId != null && token != null) {
        await FirebaseFirestore.instance.collection('users').doc(userId).set({
          'fcmTokens': FieldValue.arrayUnion([token]),
          'lastTokenUpdate': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
        
        print("FCM Token mis à jour : $token");
      }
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
    try {
      await FirebaseFirestore.instance
          .collection('pendingNotifications')
          .add({
            'userId': userId,
            'title': title,
            'body': body,
            'payload': payload,
            'createdAt': FieldValue.serverTimestamp(),
            'sent': false,
            'attempts': 0
          });
      print("Notification stockée pour envoi ultérieur");
    } catch (e) {
      print("Erreur stockage notification: $e");
    }
  }
  
  Future<void> checkPendingNotifications() async {
    try {
      String? userId = FirebaseAuth.instance.currentUser?.uid;
      if (userId == null) {
        print("Aucun utilisateur connecté pour vérifier les notifications en attente");
        return;
      }

      QuerySnapshot pendingNotifications = await FirebaseFirestore.instance
          .collection('pendingNotifications')
          .where('userId', isEqualTo: userId)
          .where('sent', isEqualTo: false)
          .where('attempts', isLessThan: 3) // Limiter les tentatives
          .get();

      if (pendingNotifications.docs.isEmpty) {
        print("Aucune notification en attente");
        return;
      }

      print("${pendingNotifications.docs.length} notifications en attente trouvées");
      
      for (var doc in pendingNotifications.docs) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
        
        await showLocalNotification(
          data['title'] ?? "Sans titre",
          data['body'] ?? "Notification",
          Map<String, String>.from(data['payload'] ?? {}),
        );
        
        // Marquer comme envoyée
        await doc.reference.update({
          'sent': true, 
          'deliveredAt': FieldValue.serverTimestamp()
        });
        
        print("Notification en attente traitée: ${data['title']}");
      }
    } catch (e) {
      print("Erreur vérification notifications en attente: $e");
    }
  }
  
  Future<void> showLocalNotification(
    String title,
    String body,
    Map<String, String> payload,
  ) async {
    try {
      // Créer un ID unique basé sur le temps
      final int notificationId = DateTime.now().millisecondsSinceEpoch % 100000;
      
      // Pour Android
      final AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
        'high_importance_channel',
        'High Importance Notifications',
        channelDescription: 'This channel is used for important notifications',
        importance: Importance.max,
        priority: Priority.high,
        icon: '@mipmap/logo',
        playSound: true,
        enableVibration: true,
        visibility: NotificationVisibility.public,
        fullScreenIntent: true,
        category: AndroidNotificationCategory.message,
        // Ajouter des styles supplémentaires si nécessaire
        styleInformation: BigTextStyleInformation(body),
      );

      // Pour iOS
      const DarwinNotificationDetails iOSDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
        interruptionLevel: InterruptionLevel.active,
        threadIdentifier: 'djaye_app_notifications',
      );

      final NotificationDetails platformDetails = NotificationDetails(
        android: androidDetails,
        iOS: iOSDetails,
      );

      // Montrer la notification avec un payload JSON
      await _flutterLocalNotificationsPlugin.show(
        notificationId,
        title,
        body,
        platformDetails,
        payload: jsonEncode(payload),
      );

      print("Notification locale affichée: $title - $body (ID: $notificationId)");
    } catch (e) {
      print("Erreur affichage notification locale: $e");
    }
  }
}