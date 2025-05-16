import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:djaye/firebase_options.dart';
import 'package:djaye/pages/auth/redirection_page.dart';
import 'package:djaye/pages/community/community_screen.dart';
import 'package:djaye/pages/community/enhanced_community_screen.dart';
import 'package:djaye/pages/home/home.dart';
import 'package:djaye/pages/mood/mood_selection_screen.dart';
import 'package:djaye/pages/parcours/documentation/historique_parcours.dart';
import 'package:djaye/pages/parcours/parcours_creation_page.dart';
import 'package:djaye/pages/profil/page_profil.dart';
import 'package:djaye/pages/voice/voice_search_widget.dart';
import 'package:djaye/providers/theme_provider.dart';
import 'package:djaye/services/location/location_service.dart';
import 'package:djaye/services/notifications/push_notifications.dart';
import 'package:djaye/services/notifications/user_presence.dart';
import 'package:djaye/widgets/nav/nav.dart';
import 'package:djaye/utils/mood_emojis.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/services.dart';
import 'package:icons_plus/icons_plus.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';
import 'package:provider/provider.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart'; 
import 'package:intl/date_symbol_data_local.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  await initializeDateFormatting('fr_FR');
  
  // Chargement du fichier .env pour Mapbox
  await setup();
  
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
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

  runApp(MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (_) => ThemeProvider()),
      ChangeNotifierProvider(create: (_) => StorageService()),
      Provider<PushNotification>.value(value: pushNotificationService),

    ],
    child: MyApp(),
  ));
}

Future<void> setup() async{
  //initialisation du env
  await dotenv.load(fileName: ".env");
  MapboxOptions.setAccessToken(dotenv.env["MAPBOX_ACCESS_TOKEN"]!);
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, _) {
        return MaterialApp(
          title: 'Djaye',
          home: RedirectionPage(), 
          // home: MainApp(), 
          debugShowCheckedModeBanner: false,
          theme: themeProvider.getTheme(),
        );
      },
    );
  }
}

class MoodCheckWrapper extends StatefulWidget {
  const MoodCheckWrapper({super.key});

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
    // Assurance que la permission de localisation est gérée
    await LocationService.checkLocationPermission();
    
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

class _MainAppState extends State<MainApp> with WidgetsBindingObserver {
  int _selectedIndex = 0;
  String? _currentMood;
  late Parcours _testParcours;
  bool _showVoiceSearch = false;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  late List<Widget> _screens;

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
  UserPresenceService? _presenceService;
  @override
  void initState() {
    super.initState();
        WidgetsBinding.instance.addObserver(this);  
    _loadCurrentMood();
    _testParcours = createTestParcours(); 
        _updateUserOnlineStatus(true);
            _setupPresenceService();
    
    FirebaseAuth.instance.authStateChanges().listen(_onAuthStateChanged);
    
    _screens = [
      HomeScreen(),
      // ParcoursScreen(parcours: _testParcours), 
      HistoriqueParcoursPage(),
      EnhancedCommunityScreen(),
      // ParcoursMainPage(),
      ProfilePage(),
      // CommunityScreen(),
    ];
  }
 void _onAuthStateChanged(User? user) {
    if (user != null) {
      _setupPresenceService();
    } else {
      _presenceService?.dispose();
      _presenceService = null;
    }
  }
  
  Future<void> _setupPresenceService() async {
    if (FirebaseAuth.instance.currentUser != null && _presenceService == null) {
      _presenceService = await UserPresenceService.initialize();
      await _presenceService!.startTracking();
    }
  }
   @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _updateUserOnlineStatus(false);
     _presenceService?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _updateUserOnlineStatus(true);
    } else if (state == AppLifecycleState.paused || 
              state == AppLifecycleState.detached ||
              state == AppLifecycleState.inactive) {
      _updateUserOnlineStatus(false);
    }
    
    if (FirebaseAuth.instance.currentUser == null) return;
    
    switch (state) {
      case AppLifecycleState.resumed:
        // L'app est au premier plan, le service de présence gère déjà cet état
        _presenceService?.startTracking();
        break;
      case AppLifecycleState.inactive:
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
        // L'app est en arrière-plan ou fermée
        _presenceService?.setOffline();
        break;
      default:
        break;
    }
  }

  Future<void> _updateUserOnlineStatus(bool isOnline) async {
    final currentUser = _auth.currentUser;
    if (currentUser != null) {
      try {
        await _firestore
            .collection('users_status')
            .doc(currentUser.uid)
            .set({
              'isOnline': isOnline,
              'lastSeen': isOnline ? null : FieldValue.serverTimestamp(),
            }, SetOptions(merge: true));
      } catch (e) {
        print('Erreur lors de la mise à jour du statut en ligne: $e');
      }
    }
  }

  Future<void> _loadCurrentMood() async {
    final mood = await MoodService.getCurrentMood();
    if (mounted) {
      setState(() {
        _currentMood = mood;
      });
    }
  }
  
  void _hideVoiceSearchOverlay() {
    setState(() {
      _showVoiceSearch = false;
    });
  }
  
  void _handleVoiceSearchComplete(String query) {
    _hideVoiceSearchOverlay();
    
    if (query.isNotEmpty) {
      // Navigation vers la page de création de parcours avec la requête vocale
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ParcoursCreationPage(),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true, 
      body: Stack(
        children: [
          // Écran principal
          _screens[_selectedIndex],
          
          // Overlay de recherche vocale
          if (_showVoiceSearch)
            VoiceSearchOverlay(
              onClose: _hideVoiceSearchOverlay,
              onSearchComplete: _handleVoiceSearchComplete,
            ),
        ],
      ),
      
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
          setState(() {
            _showVoiceSearch = true;
          });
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

// Fonction pour créer un parcours de test
Parcours createTestParcours() {
  return ParcoursService().getParcoursExemples()[0];
}