import 'package:djaye_pro/pages/dashboard_page.dart';
import 'package:djaye_pro/pages/vue_ensemble.dart';
import 'package:djaye_pro/profil/page_profil.dart';
import 'package:flutter/material.dart';
import 'package:stylish_bottom_bar/stylish_bottom_bar.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => MainScreenState();
}

class MainScreenState extends State<MainScreen> {
  void _handleQrScanPress(BuildContext context) {
  setState(() => heart = !heart); // Animation de l'icône
  
  showModalBottomSheet(
    context: context,
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: Icon(Icons.event),
            title: Text("Scanner un ticket d'événement"),
            onTap: () {
              Navigator.pop(ctx);
             // _navigateToEventScanner(context);
            },
          ),
          ListTile(
            leading: Icon(Icons.table_restaurant),
            title: Text("Scanner une réservation"),
            onTap: () {
              Navigator.pop(ctx);
              // Ajoute ta logique pour les réservations
            },
          ),
        ],
      ),
    ),
  );
}

/*void _navigateToEventScanner(BuildContext context) {
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => EventScannerScreen(mode: 'event'),
    ),
  );
}*/
  int selected = 0;
  bool heart = false;
  final controller = PageController();

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      bottomNavigationBar: StylishBottomBar(
        option: AnimatedBarOptions(
          // iconSize: 32,
          // barAnimation: BarAnimation.liquid,
          iconStyle: IconStyle.animated,

          // opacity: 0.3,
        ),
        // option: DotBarOptions(
        //   dotStyle: DotStyle.tile,
        //   gradient: const LinearGradient(
        //     colors: [
        //       Colors.deepPurple,
        //       Colors.pink,
        //     ],
        //     begin: Alignment.topLeft,
        //     end: Alignment.bottomRight,
        //   ),
        // ),
        items: [
          BottomBarItem(
            icon: const Icon(Icons.house_outlined),
            selectedIcon: const Icon(Icons.house_rounded),
            selectedColor: Colors.red,
            unSelectedColor: Colors.grey,
            title: const Text('Home'),
            showBadge: true,
            badgeColor: Colors.purple,
            badgePadding: const EdgeInsets.only(left: 4, right: 4),
          ),
          BottomBarItem(
            icon: const Icon(Icons.star_border_rounded),
            selectedIcon: const Icon(Icons.star_rounded),
            selectedColor: Colors.red,
            title: const Text('Star'),
          ),
           BottomBarItem(
               icon: const Icon(
                Icons.style_outlined,
               ),
               selectedIcon: const Icon(
                 Icons.style,
              ),
              selectedColor: Colors.deepOrangeAccent,
               title: const Text('Style')),
          BottomBarItem(
              icon: const Icon(
                Icons.person_outline,
              ),
              selectedIcon: const Icon(
                Icons.person,
              ),
              selectedColor: Colors.deepPurple,
              title: const Text('Profile')),
        ],
        hasNotch: true,
        fabLocation: StylishBarFabLocation.center,
        currentIndex: selected,
        notchStyle: NotchStyle.square,
        onTap: (index) {
          if (index == selected) return;
          controller.jumpToPage(index);
          setState(() {
            selected = index;
          });
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          setState(() {
            _handleQrScanPress(context);
            heart = !heart;
          });
        },
        backgroundColor: Colors.white,
        child: Icon(
          heart ? Icons.qr_code_scanner_outlined : Icons.qr_code,
          color: Colors.red,
          size: 30,
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      body: SafeArea(
      
        child: PageView(
          
          controller: controller,
          
          children: const [
            DashboardPage(),
            UserContentPage(),
            Center(child: Text('Style')),
            ProfilePage()
          ],
        ),
      ),
    );
  }
}

