// main.dart
import 'package:djaye/detail/location_details.dart';
import 'package:djaye/onbordingpage.dart';
import 'package:djaye/payement/paiementFormulaire.dart';
import 'package:djaye/payement/recapParcour.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';


Future<void> main() async {
  // Initialisation de Flutter
  WidgetsFlutterBinding.ensureInitialized();
   await dotenv.load();
  
  // Fixer l'orientation en mode portrait uniquement
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  
  runApp(const DjayeApp());
}

class DjayeApp extends StatelessWidget {
  const DjayeApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'DJAYE',
      theme: ThemeData(
        fontFamily: 'Poppins',
        brightness: Brightness.dark,
        scaffoldBackgroundColor: Colors.black,
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent,
          elevation: 0,
          centerTitle: true,
          titleTextStyle: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
      ),
      home: Onboardingpage(), // Écran de démarrage
    );
  }
}