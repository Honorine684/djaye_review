import 'package:djaye_pro/authentication/redirection_page.dart';
import 'package:djaye_pro/firebase_options.dart';
import 'package:djaye_pro/providers/theme_provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:djaye_pro/menu/menu_page.dart';
import 'package:provider/provider.dart'; 



Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform
  );

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Obtenir l'instance du ThemeProvider
    final themeProvider = Provider.of<ThemeProvider>(context);
    
    return MaterialApp(
      title: 'Djaye_pro',
      debugShowCheckedModeBanner: false,
      theme: themeProvider.getTheme(), // Utiliser le thème du provider
      themeMode: themeProvider.isDarkMode ? ThemeMode.dark : ThemeMode.light,
      home: const Redirectionpage(),
    );
  }
}