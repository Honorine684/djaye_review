import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:djaye_plus/auth/redirection_page.dart';
import 'package:djaye_plus/notification/notifications_push.dart';
import 'package:djaye_plus/providers/theme_provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'firebase_options.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform
  );
   final pushNotificationService = await PushNotification.initialize();
  
  FirebaseMessaging.instance.onTokenRefresh.listen((newToken) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .update({'fcmToken': newToken});
    }
  });
  WidgetsBinding.instance.addPostFrameCallback((_) async {
    await pushNotificationService.checkPendingNotifications();
  });
  
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
         ChangeNotifierProvider(create: (_) => PartnerService()),
          ChangeNotifierProvider(create: (_) => StorageService()),
          Provider<PushNotification>.value(value: pushNotificationService),
      ],
      child: MyApp(),
    )
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, _) {
        return MaterialApp(
          title: 'Djaye Plus',
          
          
          home: const Redirectionpage(),
          
          debugShowCheckedModeBanner: false,
          
          theme: themeProvider.getTheme(),
          
        );
        
      },
    );
  }
}

