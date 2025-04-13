import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'package:animated_bottom_navigation_bar/animated_bottom_navigation_bar.dart';
import 'firebase_options.dart';
import 'theme_provider.dart';
import 'package:djaye_pro/pages/dashboard/dashboard_screen.dart';
import 'package:djaye_pro/pages/add_lieu/add_lieu.dart';
import 'package:djaye_pro/pages/home/home.dart';
import 'package:djaye_pro/pages/profil/profil_page.dart';
import 'package:djaye_pro/firebase_options.dart';
import 'package:djaye_pro/pages/test/morph.dart';
import 'package:djaye_pro/widgets/navbar.dart';
import 'package:djaye_pro/providers/theme_provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';
import 'package:provider/provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform
  );

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
      ],
      child: MyApp(),
    )
  );
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, _) {
        return MaterialApp(
          title: 'Djaye Pro',
          home: MainApp(),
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

  final List<Widget> _screens = [
    AdminDashboardScreen(),
    Addlieu(),
    Home(),
    // FuturisticDesignPage(),
    ProfilePage(),
  ];

  final List<IconData> _icons = [
    Icons.dashboard,
    Icons.category,
    Icons.date_range_outlined,
    Icons.person_outline_outlined,
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true, 
      body: _screens[_selectedIndex],
      floatingActionButton: FloatingActionButton(
        elevation: 8,
        backgroundColor: Colors.transparent,
        child: Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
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
          child: const Icon(
            Icons.add,
            color: Colors.white,
            size: 30,
          ),
        ),
        onPressed: () {
          setState(() {
            _selectedIndex = 2; 
          });
        },
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: FuturisticNavBar(
        selectedIndex: _selectedIndex,
        onTap: (index) => setState(() => _selectedIndex = index),
        icons: _icons,
        primaryColor: Theme.of(context).colorScheme.primary,
        backgroundColor: Theme.of(context).colorScheme.background,
      ),
    );
  }
}
