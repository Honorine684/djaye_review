import 'package:djaye/firebase_options.dart';
import 'package:djaye/pages/mood/mood_selection_screen.dart';
import 'package:djaye/providers/theme_provider.dart';
import 'package:djaye/test/items/user_home_page.dart';
import 'package:djaye/widgets/nav/nav.dart';
import 'package:djaye/utils/mood_emojis.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:icons_plus/icons_plus.dart';
import 'package:provider/provider.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';


Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  runApp(MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (_) => ThemeProvider()),
    ],
    child: MyApp(),
  ));
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, _) {
        return MaterialApp(
          title: 'Djaye Plus',
          home: MoodCheckWrapper(),
          debugShowCheckedModeBanner: false,
          theme: themeProvider.getTheme(),
        );
      },
    );
  }
}


class MoodCheckWrapper extends StatefulWidget {
  const MoodCheckWrapper({Key? key}) : super(key: key);

  @override
  _MoodCheckWrapperState createState() => _MoodCheckWrapperState();
}

class _MoodCheckWrapperState extends State<MoodCheckWrapper> {
  bool _isLoading = true;
  bool _shouldShowMoodScreen = false;

  @override
  void initState() {
    super.initState();
    _checkMoodStatus();
  }

  Future<void> _checkMoodStatus() async {
    
    final shouldUpdate = await MoodService.shouldUpdateMood();
    
    setState(() {
      _shouldShowMoodScreen = shouldUpdate;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      
      return Scaffold(
        body: Center(
          child: CircularProgressIndicator(
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
      );
    } else if (_shouldShowMoodScreen) {
      
      return MoodSelectionScreen();
    } else {
      
      return MainApp();
    }
  }
}

class MainApp extends StatefulWidget {
  const MainApp({super.key});

  @override
  _MainAppState createState() => _MainAppState();
}

class _MainAppState extends State<MainApp> {
  int _selectedIndex = 0;
  String? _currentMood;

  final List<Widget> _screens = [
    UserHomePage(),
    UserHomePage(),
    UserHomePage(),
    UserHomePage(),
  ];

  
  final List<IconData> _activeNavIcons = [
    FontAwesome.compass_solid,
    Iconsax.search_normal_1_bold,
    Iconsax.messages_2_bold,
    Iconsax.user_bold,
  ];

  final List<IconData> _navIcons = [
    FontAwesome.compass,
    Iconsax.search_normal_1_outline,
    Iconsax.messages_2_outline,
    Iconsax.user_outline,
  ];

  @override
  void initState() {
    super.initState();
    _loadCurrentMood();
  }

  Future<void> _loadCurrentMood() async {
    final mood = await MoodService.getCurrentMood();
    if (mounted) {
      setState(() {
        _currentMood = mood;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true, 
      body: _screens[_selectedIndex],
      
      floatingActionButton: Stack(
        children: [
          _buildFloatingActionButton(context),
          if (_currentMood != null)
            Positioned(
              right: 0,
              child: Container(
                padding: EdgeInsets.all(2),
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color(MoodService.getSuggestionsForMood(_currentMood!).containsKey('mood_color') 
                        ? MoodService.getSuggestionsForMood(_currentMood!)['mood_color'] 
                        : 0xFF6C4BFB),
                  ),
                  child: Center(
                    child: Text(
                      MoodUtils.getMoodEmoji(_currentMood),
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: _buildBottomNavigationBar(context),
    );
  }

  

  Widget _buildFloatingActionButton(BuildContext context) {
    return Container(
      width: 65,
      height: 65,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Theme.of(context).colorScheme.primary,
            Theme.of(context).colorScheme.secondary,
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: Theme.of(context).colorScheme.primary.withOpacity(0.4),
            blurRadius: 12,
            spreadRadius: 2,
          ),
        ],
      ),
      child: FloatingActionButton(
        backgroundColor: Colors.transparent,
        elevation: 0,
        highlightElevation: 0,
        onPressed: () {
          
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(_currentMood != null 
                  ? 'Votre humeur actuelle: $_currentMood. Tapez à nouveau pour changer.' 
                  : 'Assistant vocal activé'),
              action: SnackBarAction(
                label: 'Changer',
                onPressed: () {
                  Navigator.push(
                    context, 
                    MaterialPageRoute(builder: (_) => MoodSelectionScreen())
                  ).then((_) => _loadCurrentMood());
                },
              ),
            ),
          );
        },
        child: Icon(
          Iconsax.microphone_2_bold,
          color: Colors.white,
          size: 30,
        ),
      ),
    );
  }

  Widget _buildBottomNavigationBar(BuildContext context) {
    return EnhancedGlassmorphicNavBar(
      iconList: _navIcons,
      activeIconList: _activeNavIcons,
      activeIndex: _selectedIndex,
      onTap: (index) {
        setState(() {
          _selectedIndex = index;
        });
      },
    );
  }
}