import 'package:djaye_plus/chats/discussions.dart';
import 'package:djaye_plus/pages/add_event/add_event.dart';
import 'package:djaye_plus/pages/add_lieu/add_lieu.dart';
import 'package:djaye_plus/pages/dashboard/dashboard_screen.dart';
import 'package:djaye_plus/pages/profil/profil_page.dart';
import 'package:djaye_plus/pages/transaction.dart';
import 'package:djaye_plus/providers/theme_provider.dart';
import 'package:flutter_speed_dial/flutter_speed_dial.dart';
import 'package:flutter/material.dart';
import 'package:stylish_bottom_bar/stylish_bottom_bar.dart';
import 'package:provider/provider.dart';



class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => MainScreenState();
}

class MainScreenState extends State<MainScreen> {
  int selected = 0;
  final controller = PageController();
  
  final ValueNotifier<bool> isSpeedDialOpen = ValueNotifier<bool>(false);

  @override
  void dispose() {
    controller.dispose();
    isSpeedDialOpen.dispose();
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
                iconStyle: IconStyle.animated,
              ),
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
          floatingActionButton: SpeedDial(
            openCloseDial: isSpeedDialOpen,
            animatedIcon: AnimatedIcons.add_event,
            overlayColor: Colors.black.withOpacity(0.4),
            spacing: 10,
            children: [
              SpeedDialChild(
                child: const Icon(Icons.place, color: Colors.white),
                backgroundColor: Colors.green,
                label: 'Ajouter Lieu',
                onTap: () => Navigator.push(
                  context, 
                  MaterialPageRoute(builder: (_) => const Addlieu())
                ),
              ),
              SpeedDialChild(
                child: const Icon(Icons.event, color: Colors.white),
                backgroundColor: Colors.blue,
                label: 'Ajouter Événement',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AddEvent())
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
                    theme.colorScheme.primary,
                    theme.colorScheme.primary.withOpacity(0.7),
                  ],
                ),
                boxShadow: [
                  BoxShadow(
                    color: theme.colorScheme.primary.withOpacity(0.5),
                    blurRadius: 15,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: const Icon(Icons.add, color: Colors.white, size: 30),
            ),
          ),
          floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
          backgroundColor: theme.colorScheme.surface,
          body: SafeArea(
            child: PageView(
              controller: controller,
              children: [
                const AdminDashboardScreen(), 
                const WalletScreen(),
                const DiscussionsList(),
                const ProfilePage() 
              ],
            ),
          ),
        );
      },
    );
  }
}



