import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:djaye_plus/auth/redirection_page.dart';
import 'package:djaye_plus/notification/notifications_push.dart';
import 'package:djaye_plus/pages/add_event/add_event.dart';
import 'package:djaye_plus/providers/theme_provider.dart';
import 'package:djaye_plus/widgets/navbar.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_speed_dial/flutter_speed_dial.dart';
import 'package:provider/provider.dart';
import 'firebase_options.dart';
import 'package:djaye_plus/pages/dashboard/dashboard_screen.dart';
import 'package:djaye_plus/pages/add_lieu/add_lieu.dart';
import 'package:djaye_plus/pages/profil/profil_page.dart';
// import 'package:djaye_shared_services/djaye_shared_services.dart';
import 'package:djaye_plus/partner/partner_service.dart';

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
          title: 'Djaye Pro',
          
          home: const Redirectionpage(),
          
          debugShowCheckedModeBanner: false,
          theme: themeProvider.getTheme(),
        
        );
      },
    );
  }
}

class MainApp extends StatefulWidget {
  const MainApp({super.key});

  @override
  _MainAppState createState() => _MainAppState();
}

class _MainAppState extends State<MainApp> {
  int _selectedIndex = 0;
  final ValueNotifier<bool> isSpeedDialOpen = ValueNotifier(false);

  final List<Widget> _screens = [
    AdminDashboardScreen(),  
    SizedBox.shrink(),       
    SizedBox.shrink(),       
    ProfilePage(),           
  ];

  final List<IconData> _icons = [
    Icons.dashboard,
    Icons.category,          
    Icons.date_range_outlined, 
    Icons.person_outline_outlined,
  ];

  @override
  void dispose() {
    isSpeedDialOpen.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      body: _screens[_selectedIndex], 
      
      floatingActionButton: SpeedDial(
        openCloseDial: isSpeedDialOpen,
        animatedIcon: AnimatedIcons.add_event,
        overlayColor: Colors.black.withOpacity(0.4),
        spacing: 10,
        children: [
          SpeedDialChild(
            child: Icon(Icons.place, color: Colors.white),
            backgroundColor: Colors.green,
            label: 'Ajouter Lieu',
            onTap: () => Navigator.push(
              context, 
              MaterialPageRoute(builder: (_) => Addlieu())
            ),
          ),
          SpeedDialChild(
            child: Icon(Icons.event, color: Colors.white),
            backgroundColor: Colors.blue,
            label: 'Ajouter Événement',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => AddEvent())
            ),
          ),
        ],
        child: Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              colors: [
                Theme.of(context).colorScheme.primary,
                Theme.of(context).colorScheme.primary.withOpacity(0.7),
              ],
            ),
            boxShadow: [
              BoxShadow(
                color: Theme.of(context).colorScheme.primary.withOpacity(0.5),
                blurRadius: 15,
                spreadRadius: 2,
              ),
            ],
          ),
          child: Icon(Icons.add, color: Colors.white, size: 30),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      
      bottomNavigationBar: FuturisticNavBar(
        selectedIndex: _selectedIndex,
        onTap: (index) {
          setState(() => _selectedIndex = index);
        },
        icons: _icons,
        primaryColor: Theme.of(context).colorScheme.primary,
        backgroundColor: Theme.of(context).colorScheme.surface,
      ),
    );
  }
}