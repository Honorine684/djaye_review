import 'package:djaye_pro/widgets/theme_toggle_widget.dart';
import 'package:flutter/material.dart';
import 'package:djaye_pro/providers/theme_provider.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: color.surface,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text('Mon Profil', style: TextStyle(color: isDark ? Colors.white : Colors.black87)),
        actions: [
          ThemeToggleIcon(),
        ],
      ),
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
            const SizedBox(height: 10),
            
            // Theme toggle switch with label
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    isDark ? Icons.dark_mode : Icons.light_mode,
                    color: color.primary,
                  ),
                  SizedBox(width: 10),
                  Text(
                    isDark ? 'Mode sombre' : 'Mode clair',
                    style: TextStyle(color: color.primary),
                  ),
                  Spacer(),
                  ThemeToggle(),
                ],
              ),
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