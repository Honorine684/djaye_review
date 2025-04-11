import 'package:djaye_pro/pages/dashboard/dashboard_screen.dart';
import 'package:djaye_pro/pages/add_event/addEvent.dart';
import 'package:djaye_pro/pages/home/home.dart';
import 'package:djaye_pro/pages/profil/profil_page.dart';
import 'package:djaye_pro/firebase_options.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:animated_bottom_navigation_bar/animated_bottom_navigation_bar.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform
  );

  // final categoryService = CategoryService();
  // await categoryService.initializeCategories();

  runApp(MaterialApp(
    home: MainApp(),
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      primaryColor: Color(0xFF228B22), 
      colorScheme: ColorScheme.light(
        primary: Color(0xFF228B22),
        secondary: Color(0xFFFFA500), 
        tertiary: Color(0xFFE63946), 
        surface: Colors.white,
      ),
      fontFamily: 'Comic Neue',
    )
  ));
}

class MainApp extends StatefulWidget {
  @override
  _MainAppState createState() => _MainAppState();
}

class _MainAppState extends State<MainApp> {
  int _selectedIndex = 0;
  
  final List<Widget> _screens = [
    Home(),
    AdminDashboardScreen(),
    Addlieu(),
    ProfilePage(),
  ];
  
  final List<IconData> _icons = [
    Icons.home,
    Icons.dashboard,
    Icons.add_circle,
    Icons.person,
  ];

  final List<String> _titles = [
    'Accueil',
    'Tableau de bord',
    'Ajouter',
    'Profil',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _screens[_selectedIndex],
      floatingActionButton: FloatingActionButton(
        backgroundColor: Theme.of(context).colorScheme.primary,
        child: Icon(Icons.add),
        onPressed: () {
          setState(() {
            _selectedIndex = 2; // Index de l'écran Addlieu
          });
        },
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: AnimatedBottomNavigationBar(
        icons: _icons,
        activeIndex: _selectedIndex,
        gapLocation: GapLocation.center,
        notchSmoothness: NotchSmoothness.softEdge,
        leftCornerRadius: 30,
        rightCornerRadius: 30,
        onTap: (index) => setState(() => _selectedIndex = index),
        activeColor: Theme.of(context).colorScheme.primary,
        inactiveColor: Colors.grey,
        backgroundColor: Colors.white,
        shadow: BoxShadow(
          color: Colors.black26,
          blurRadius: 10,
          offset: Offset(0, -3),
        ),
        iconSize: 24,
      ),
    );
  }
}