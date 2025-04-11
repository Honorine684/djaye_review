import 'package:flutter/material.dart';

class ProfileApp extends StatelessWidget {
  const ProfileApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Profile UI',
      theme: ThemeData.light(useMaterial3: true).copyWith(
        colorScheme: ColorScheme.light(
          primary: Colors.deepPurple,
          background: Colors.white,
        ),
      ),
      darkTheme: ThemeData.dark(useMaterial3: true).copyWith(
        colorScheme: ColorScheme.dark(
          primary: Colors.pinkAccent,
          background: const Color(0xFF0A0A0A),
        ),
      ),
      themeMode: ThemeMode.system,
      home: const ProfilePage(),
    );
  }
}

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: color.background,
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 20),
            CircleAvatar(
              radius: 50,
              backgroundImage: NetworkImage(
                  'https://i.pravatar.cc/150?img=32'), 
            ),
            const SizedBox(height: 10),
            Text(
              'Victoria Heard',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            Text(
              'Active since - Jul, 2019',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 20),
            _sectionTitle('Personal Information', context),
            _infoTile(Icons.email, 'Email', 'heard_j@gmail.com'),
            _infoTile(Icons.phone, 'Phone', '9898712132'),
            _infoTile(Icons.web, 'Website', 'www.randomweb.com'),
            _infoTile(Icons.location_on, 'Location', 'Antigua'),
            const SizedBox(height: 16),
            _sectionTitle('Utilities', context),
            _actionTile(Icons.download, 'Downloads'),
            _actionTile(Icons.analytics, 'Usage Analytics'),
            _actionTile(Icons.help, 'Ask Help-Desk'),
            _actionTile(Icons.logout, 'Log-Out'),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String text, BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          text,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: Theme.of(context).colorScheme.primary,
              ),
        ),
      ),
    );
  }

  Widget _infoTile(IconData icon, String label, String value) {
    return ListTile(
      leading: Icon(icon, color: Colors.grey),
      title: Text(label),
      trailing: Text(value, style: TextStyle(fontSize: 13),),
    );
  }

  Widget _actionTile(IconData icon, String title) {
    return ListTile(
      leading: Icon(icon),
      title: Text(title),
      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
      onTap: () {}, 
    );
  }
}
