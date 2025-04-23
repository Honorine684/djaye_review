import 'package:djaye_pro/chats/discussions.dart';
import 'package:djaye_pro/pages/dashboard_page.dart';
import 'package:djaye_pro/pages/vue_ensemble.dart';
import 'package:djaye_pro/profil/page_profil.dart';
import 'package:djaye_pro/ticket/ticket_scan.dart';
import 'package:flutter/material.dart';
import 'package:stylish_bottom_bar/stylish_bottom_bar.dart';
import 'package:provider/provider.dart';
import 'package:djaye_pro/providers/theme_provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => MainScreenState();
}

class MainScreenState extends State<MainScreen> {
  int selected = 0;
  bool heart = false;
  final controller = PageController();
  String currentEventId = ''; 
  bool isLoading = true; 

  @override
  void initState() {
    super.initState();
    fetchCurrentEventId();
  }

  Future<void> fetchCurrentEventId() async {
    try {
      final eventDoc = await FirebaseFirestore.instance
          .collection('evenements')
          .limit(1)
          .get();

      if (eventDoc.docs.isNotEmpty) {
        setState(() {
          currentEventId = eventDoc.docs.first.id;
          isLoading = false;
        });
      } else {
        setState(() {
          currentEventId = '';
          isLoading = false;
        });
        debugPrint('Aucun événement actif trouvé');
      }
    } catch (e) {
      setState(() {
        isLoading = false;
      });
      debugPrint('Erreur lors de la récupération de l\'événement: $e');
    }
  }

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
          floatingActionButton: FloatingActionButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => EventScannerScreen(),
                ),
              );

              setState(() {
                heart = !heart;
              });
            },
            backgroundColor: theme.colorScheme.surface,
            foregroundColor: isLoading || currentEventId.isEmpty
                ? theme.colorScheme.onSurface.withOpacity(0.5) 
                : theme.colorScheme.primary,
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