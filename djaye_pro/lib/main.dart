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
   home: ProfileApp(),
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      scaffoldBackgroundColor: Colors.white,
      primaryColor:Color(0xffF6CFF3),
    
      colorScheme: ColorScheme.light(
     primary: Colors.blue, 
    ),)));
}
