
import 'package:djaye_plus/menu/menu_form.dart';
import 'package:djaye_plus/menu/menu_scanner_page.dart';
import 'package:flutter/material.dart';

class MenuChoicePage extends StatelessWidget {
  final String lieuId;

  const MenuChoicePage({super.key, required this.lieuId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ajouter un menu'),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              'Comment souhaitez-vous ajouter le menu?',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 40),
            _buildOptionCard(
              context,
              icon: Icons.scanner,
              title: 'Scanner le menu',
              subtitle: 'Utilisez la caméra pour scanner le menu',
              onTap: () => _navigateToScanPage(context),
            ),
            const SizedBox(height: 20),
            _buildOptionCard(
              context,
              icon: Icons.edit_note,
              title: 'Saisie manuelle',
              subtitle: 'Remplissez le formulaire manuellement',
              onTap: () => _navigateToFormPage(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOptionCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 4,
      margin: const EdgeInsets.symmetric(horizontal: 20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              Icon(icon, size: 40, color: Theme.of(context).primaryColor),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }

  void _navigateToScanPage(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => OCRMenuScanner(lieuId: lieuId),
      ),
    );
  }

  void _navigateToFormPage(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => MenuEditorScreen(lieuId),
      ),
    );
  }
}