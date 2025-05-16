import 'package:djaye/ai/services/ai_provider_service.dart';
import 'package:djaye/ai/services/unified_ai_service.dart';
import 'package:djaye/providers/theme_constants.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:djaye/providers/theme_provider.dart';
import 'package:icons_plus/icons_plus.dart';

class AISettingsSection extends StatefulWidget {
  const AISettingsSection({Key? key}) : super(key: key);

  @override
  State<AISettingsSection> createState() => _AISettingsSectionState();
}

class _AISettingsSectionState extends State<AISettingsSection> {
  final UnifiedAIService _aiService = UnifiedAIService.instance;
  
  AIProvider _selectedProvider = AIProvider.openai;
  String _currentProviderName = 'OpenAI';
  bool _isLoading = true;
  Map<String, bool> _apiKeysAvailable = {'openai': false, 'gemini': false};
  
  @override
  void initState() {
    super.initState();
    _loadSettings();
  }
  
  Future<void> _loadSettings() async {
    final provider = await AIProviderService.instance.getCurrentProvider();
    final providerName = await _aiService.getCurrentProviderName();
    final apiKeys = await _aiService.checkApiKeys();
    
    if (mounted) {
      setState(() {
        _selectedProvider = provider;
        _currentProviderName = providerName;
        _apiKeysAvailable = apiKeys;
        _isLoading = false;
      });
    }
  }
  
  Future<void> _changeProvider(AIProvider provider) async {
    setState(() => _isLoading = true);
    
    await _aiService.setProvider(provider);
    final providerName = await _aiService.getCurrentProviderName();
    
    if (mounted) {
      setState(() {
        _selectedProvider = provider;
        _currentProviderName = providerName;
        _isLoading = false;
      });
      
      // Afficher un message de confirmation
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Modèle d\'IA changé pour $providerName'),
          backgroundColor: DjayeColors.success,
        ),
      );
    }
  }
  
  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDarkMode = themeProvider.isDarkMode;
    
    final backgroundColor = isDarkMode 
        ? DjayeColors.darkSurface 
        : DjayeColors.lightSurface;
        
    final textColor = isDarkMode
        ? DjayeColors.lightText
        : DjayeColors.darkText;
    
    return Card(
      margin: EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.smart_toy, color: DjayeColors.primary),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Paramètres Intelligence Artificielle',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: textColor,
                    ),
                  ),
                ),
              ],
            ),
            Divider(height: 24),
            _isLoading
                ? Center(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: CircularProgressIndicator(),
                    ),
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Modèle d\'IA actuel: $_currentProviderName',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: textColor,
                        ),
                      ),
                      SizedBox(height: 16),
                      Text(
                        'Changer de modèle d\'IA:',
                        style: TextStyle(
                          fontSize: 14,
                          color: textColor.withOpacity(0.8),
                        ),
                      ),
                      SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          _buildProviderButton(
                            context,
                            'OpenAI',
                            Icons.auto_awesome,
                            AIProvider.openai,
                            _apiKeysAvailable['openai'] ?? false,
                          ),
                          _buildProviderButton(
                            context,
                            'Gemini',
                            Iconsax.google_1_bold,
                            AIProvider.gemini,
                            _apiKeysAvailable['gemini'] ?? false,
                          ),
                        ],
                      ),
                      if (!_apiKeysAvailable['openai']! || !_apiKeysAvailable['gemini']!)
                        Padding(
                          padding: EdgeInsets.only(top: 16),
                          child: Text(
                            'Remarque: Certains modèles d\'IA nécessitent une clé API dans votre fichier .env',
                            style: TextStyle(
                              fontSize: 12,
                              fontStyle: FontStyle.italic,
                              color: DjayeColors.warning,
                            ),
                          ),
                        ),
                    ],
                  ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildProviderButton(
    BuildContext context,
    String name,
    IconData icon,
    AIProvider provider,
    bool isKeyAvailable,
  ) {
    final bool isSelected = _selectedProvider == provider;
    
    return Expanded(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 8),
        child: ElevatedButton(
          // Le bouton est toujours cliquable s'il n'est pas déjà sélectionné
          onPressed: !isSelected 
              ? () => _changeProvider(provider)
              : null,
          style: ElevatedButton.styleFrom(
            backgroundColor: isSelected
                ? DjayeColors.primary
                : Colors.grey.withOpacity(0.1),
            foregroundColor: isSelected
                ? Colors.white
                : DjayeColors.primary,
            disabledBackgroundColor: DjayeColors.primary,
            disabledForegroundColor: Colors.white,
            elevation: isSelected ? 2 : 0,
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(
                color: isSelected
                    ? Colors.transparent
                    : DjayeColors.primary.withOpacity(0.5),
                width: 1,
              ),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 24,
                color: isSelected
                    ? Colors.white
                    : DjayeColors.primary,
              ),
              SizedBox(height: 8),
              Text(
                name,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                ),
              ),
              if (!isKeyAvailable)
                Text(
                  '(Clé manquante)',
                  style: TextStyle(
                    fontSize: 10,
                    color: isSelected
                        ? Colors.white.withOpacity(0.8)
                        : Colors.red.withOpacity(0.8),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}