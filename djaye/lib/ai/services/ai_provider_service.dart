import 'package:shared_preferences/shared_preferences.dart';

enum AIProvider {
  openai,
  gemini
}

class AIProviderService {
  static const String _aiProviderKey = 'ai_provider_key';
  
  // Singleton instance
  static AIProviderService? _instance;
  static AIProviderService get instance => _instance ??= AIProviderService._();
  
  // Private constructor
  AIProviderService._();
  
  // Get current AI provider (default: OpenAI)
  Future<AIProvider> getCurrentProvider() async {
    final prefs = await SharedPreferences.getInstance();
    final providerString = prefs.getString(_aiProviderKey);
    
    if (providerString == null) {
      // Default to OpenAI if not set
      return AIProvider.openai;
    }
    
    return AIProvider.values.firstWhere(
      (provider) => provider.toString() == providerString,
      orElse: () => AIProvider.openai
    );
  }
  
  // Save AI provider selection
  Future<void> setProvider(AIProvider provider) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_aiProviderKey, provider.toString());
  }
  
  // Get provider name for display
  static String getProviderName(AIProvider provider) {
    switch (provider) {
      case AIProvider.openai:
        return 'OpenAI';
      case AIProvider.gemini:
        return 'Gemini';
      default:
        return 'OpenAI';
    }
  }
}
