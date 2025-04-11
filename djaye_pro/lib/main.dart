import 'package:djaye_pro/Pages/dashboard_screen.dart';
import 'package:djaye_pro/Pages/addEvent.dart';
import 'package:djaye_pro/Pages/home/home.dart';
import 'package:djaye_pro/Pages/profil/profil_page.dart';
import 'package:djaye_pro/firebase_options.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform
  );

  // final categoryService = CategoryService();
  // await categoryService.initializeCategories();

   runApp(MaterialApp(
   home: Addlieu(),
    debugShowCheckedModeBanner: false,
         theme: ThemeData(
        primaryColor: Color(0xFF228B22), 
        colorScheme: ColorScheme.light(
          primary: Color(0xFF228B22),
          secondary: Color(0xFFFFA500), 
          tertiary: Color(0xFFE63946), 
          surface: Colors.white,
        ),
        fontFamily: 'Comic Neue',)));
}
