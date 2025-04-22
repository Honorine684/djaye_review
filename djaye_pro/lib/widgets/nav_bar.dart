import 'package:djaye_pro/chats/discussions.dart';
import 'package:djaye_pro/pages/dashboard_page.dart';
import 'package:djaye_pro/pages/vue_ensemble.dart';
import 'package:djaye_pro/profil/page_profil.dart';
import 'package:flutter/material.dart';
import 'package:stylish_bottom_bar/stylish_bottom_bar.dart';
import 'package:provider/provider.dart';
import 'package:djaye_pro/providers/theme_provider.dart';
import 'package:djaye_pro/chats/discussions.dart' hide ThemeProvider;

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => MainScreenState();
}

class MainScreenState extends State<MainScreen> {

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
    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, _) {
        final ThemeData theme = Theme.of(context);
        
        return Scaffold(
          extendBody: true,
          bottomNavigationBar: Container(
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

                BottomBarItem(
                  icon: Icon(Icons.house_outlined, color: theme.colorScheme.onSurface.withOpacity(0.7)),
                  selectedIcon: Icon(Icons.house_rounded, color: theme.colorScheme.primary),
                  selectedColor: theme.colorScheme.primary,
                  unSelectedColor: theme.colorScheme.onSurface.withOpacity(0.5),
                  title: Text('Home', style: TextStyle(color: theme.colorScheme.onSurface)),
                  badge: const Text('9+'),
                  showBadge: true,
                  badgeColor: theme.colorScheme.primaryContainer,
                  badgePadding: const EdgeInsets.only(left: 4, right: 4),
                ),
                BottomBarItem(
                  icon: Icon(Icons.star_border_rounded, color: theme.colorScheme.onSurface.withOpacity(0.7)),
                  selectedIcon: Icon(Icons.star_rounded, color: theme.colorScheme.primary),
                  selectedColor: theme.colorScheme.primary,
                  unSelectedColor: theme.colorScheme.onSurface.withOpacity(0.5),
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
          backgroundColor: theme.colorScheme.surface,
          body: SafeArea(
            child: PageView(
              controller: controller,
              children: [
                const DashboardPage(), 
                const UserContentPage(), 
                DiscussionsList(),
                const ProfilePage() 
              ],
            ),
          ),
        );
      },
    );
  }
}