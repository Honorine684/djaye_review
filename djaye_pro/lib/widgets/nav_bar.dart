import 'package:djaye_pro/pages/dashboard_page.dart';
import 'package:djaye_pro/pages/vue_ensemble.dart';
import 'package:djaye_pro/profil/page_profil.dart';
import 'package:flutter/material.dart';
import 'package:stylish_bottom_bar/stylish_bottom_bar.dart';
import 'package:provider/provider.dart';
import 'package:djaye_pro/providers/theme_provider.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => MainScreenState();
}

class MainScreenState extends State<MainScreen> {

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
    // Nous utilisons Consumer pour reconstruire le widget à chaque changement de thème
    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, _) {
        // Obtenir les couleurs du thème actuel
        final ThemeData theme = Theme.of(context);
        
        return Scaffold(
          extendBody: true,
          // MODE NUIT: Ajouter backgroundColor: Theme.of(context).colorScheme.surface
          bottomNavigationBar: Container(
            // Utiliser un Container pour forcer un style de fond sur la StylishBottomBar
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              boxShadow: [
                BoxShadow(
                  color: theme.colorScheme.onSurface.withOpacity(0.1),
                  blurRadius: 8,
                  spreadRadius: 1,
                  offset: const Offset(0, -1),
                ),
              ],
            ),
            child: StylishBottomBar(
              backgroundColor: theme.colorScheme.surface,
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
                // MODE NUIT: Remplacer Colors.red par Theme.of(context).colorScheme.primary
                // MODE NUIT: Remplacer Colors.grey par Theme.of(context).colorScheme.onSurface.withOpacity(0.5)
                BottomBarItem(
                  icon: Icon(Icons.house_outlined, color: theme.colorScheme.onSurface.withOpacity(0.7)),
                  selectedIcon: Icon(Icons.house_rounded, color: theme.colorScheme.primary),
                  selectedColor: theme.colorScheme.primary,
                  unSelectedColor: theme.colorScheme.onSurface.withOpacity(0.5),
                  title: Text('Home', style: TextStyle(color: theme.colorScheme.onSurface)),
                  badge: const Text('9+'),
                  showBadge: true,
                  // MODE NUIT: Remplacer Colors.purple par Theme.of(context).colorScheme.primaryContainer
                  badgeColor: theme.colorScheme.primaryContainer,
                  badgePadding: const EdgeInsets.only(left: 4, right: 4),
                ),
                BottomBarItem(
                  icon: Icon(Icons.star_border_rounded, color: theme.colorScheme.onSurface.withOpacity(0.7)),
                  selectedIcon: Icon(Icons.star_rounded, color: theme.colorScheme.primary),
                  selectedColor: theme.colorScheme.primary,
                  unSelectedColor: theme.colorScheme.onSurface.withOpacity(0.5),
                  // unSelectedColor: Colors.purple,
                  // backgroundColor: Colors.orange,
                  title: Text('Star', style: TextStyle(color: theme.colorScheme.onSurface)),
                ),
                BottomBarItem(
                  icon: Icon(
                    Icons.style_outlined,
                    color: theme.colorScheme.onSurface.withOpacity(0.7),
                  ),
                  selectedIcon: Icon(
                    Icons.style,
                    color: theme.colorScheme.secondary,
                  ),
                  // MODE NUIT: Remplacer Colors.deepOrangeAccent par Theme.of(context).colorScheme.secondary
                  selectedColor: theme.colorScheme.secondary,
                  unSelectedColor: theme.colorScheme.onSurface.withOpacity(0.5),
                  title: Text('Style', style: TextStyle(color: theme.colorScheme.onSurface))
                ),
                BottomBarItem(
                  icon: Icon(
                    Icons.person_outline,
                    color: theme.colorScheme.onSurface.withOpacity(0.7),
                  ),
                  selectedIcon: Icon(
                    Icons.person,
                    color: theme.colorScheme.tertiary,
                  ),
                  // MODE NUIT: Remplacer Colors.deepPurple par Theme.of(context).colorScheme.tertiary
                  selectedColor: theme.colorScheme.tertiary,
                  unSelectedColor: theme.colorScheme.onSurface.withOpacity(0.5),
                  title: Text('Profile', style: TextStyle(color: theme.colorScheme.onSurface))
                ),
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
          ),
          // MODE NUIT: Remplacer Colors.white par Theme.of(context).colorScheme.surface
          // MODE NUIT: Remplacer Colors.red par Theme.of(context).colorScheme.onPrimary
          floatingActionButton: FloatingActionButton(
            onPressed: () {
              setState(() {
                heart = !heart;
              });
            },
            backgroundColor: theme.colorScheme.surface,
            foregroundColor: theme.colorScheme.primary,
            child: Icon(
              heart ? Icons.qr_code_scanner_outlined : Icons.qr_code,
              size: 30,
            ),
          ),
          floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
          // MODE NUIT: Ajouter backgroundColor: Theme.of(context).colorScheme.background
          backgroundColor: theme.colorScheme.background,
          body: SafeArea(
            child: PageView(
              controller: controller,
              children: [
                const DashboardPage(), // MODE NUIT: Doit gérer le thème en interne
                const UserContentPage(), // MODE NUIT: Doit gérer le thème en interne
                Center(
                  child: Text(
                    'Style', 
                    style: TextStyle(color: theme.colorScheme.onBackground)
                  )
                ), // MODE NUIT: Ajouter style: TextStyle(color: Theme.of(context).colorScheme.onBackground)
                const ProfilePage() // MODE NUIT: Doit gérer le thème en interne
              ],
            ),
          ),
        );
      },
    );
  }
}