import 'package:djaye/providers/theme_constants.dart';
import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:lottie/lottie.dart';
import 'package:animated_text_kit/animated_text_kit.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:djaye/pages/parcours/parcours_creation_page.dart';
import 'dart:ui';

class ParcoursVoiceRequestWidget extends StatefulWidget {
  final Function(String)? onRequestComplete;
  
  const ParcoursVoiceRequestWidget({
    Key? key,
    this.onRequestComplete,
  }) : super(key: key);
  
  @override
  _ParcoursVoiceRequestWidgetState createState() => _ParcoursVoiceRequestWidgetState();
}

class _ParcoursVoiceRequestWidgetState extends State<ParcoursVoiceRequestWidget> with SingleTickerProviderStateMixin {
  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _isListening = false;
  String _recognizedText = '';
  bool _isInitialized = false;
  double _animatedSize = 200;
  late AnimationController _pulseController;
  
  final List<String> _suggestions = [
    "J'ai 5000 FCFA pour une sortie à Cotonou",
    "Je veux visiter les musées de Porto-Novo",
    "Propose-moi une journée à la plage",
    "Où manger bien pour 3000 FCFA ?",
    "Je cherche des activités gratuites ce soir",
  ];
  
  @override
  void initState() {
    super.initState();
    _initializeSpeech();
    
    _pulseController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 1500),
    );
    _pulseController.repeat(reverse: true);
  }
  
  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }
  
  Future<void> _initializeSpeech() async {
    bool available = await _speech.initialize(
      onStatus: _onSpeechStatus,
      onError: _onSpeechError,
    );
    
    if (mounted) {
      setState(() {
        _isInitialized = available;
      });
    }
  }
  
  void _onSpeechStatus(String status) {
    if (status == 'notListening' && mounted) {
      setState(() {
        _isListening = false;
      });
      
      // Lorsque la reconnaissance s'arrête, si on a du texte, on le transmet
      if (_recognizedText.isNotEmpty && widget.onRequestComplete != null) {
        widget.onRequestComplete!(_recognizedText);
      }
    }
  }
  
  void _onSpeechError(dynamic error) {
    if (mounted) {
      setState(() {
        _isListening = false;
      });
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur de reconnaissance vocale: $error')),
      );
    }
  }
  
  Future<void> _startListening() async {
    if (!_isInitialized) {
      await _initializeSpeech();
    }
    
    if (_isInitialized && !_isListening) {
      setState(() {
        _recognizedText = '';
        _isListening = true;
        _animatedSize = 250;
      });
      
      await _speech.listen(
        onResult: (result) {
          setState(() {
            _recognizedText = result.recognizedWords;
          });
        },
        localeId: 'fr_FR',
      );
    }
  }
  
  void _stopListening() {
    if (_isListening) {
      _speech.stop();
      setState(() {
        _isListening = false;
        _animatedSize = 200;
      });
    }
  }
  
  void _goToCreationPage() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ParcoursCreationPage(),
      ),
    );
  }
  
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Titre et explication
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              Text(
                'Explorez à votre façon',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: DjayeColors.primary,
                ),
              ),
              SizedBox(height: 8),
              Text(
                'Dites-nous ce que vous souhaitez vivre et nous vous proposerons des parcours sur mesure',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[600],
                ),
              ),
            ],
          ),
        ),
        
        // Bouton de microphone animé
        GestureDetector(
          onTap: _isListening ? _stopListening : _startListening,
          child: AnimatedContainer(
            duration: Duration(milliseconds: 300),
            width: _animatedSize,
            height: _animatedSize,
            curve: Curves.easeOutBack,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _isListening 
                  ? DjayeColors.primary.withOpacity(0.1)
                  : Colors.grey[100],
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Cercle pulsant
                if (_isListening)
                  AnimatedBuilder(
                    animation: _pulseController,
                    builder: (context, _) {
                      return Container(
                        width: 250 + (_pulseController.value * 50),
                        height: 250 + (_pulseController.value * 50),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: DjayeColors.primary.withOpacity(0.1 * (1 - _pulseController.value)),
                        ),
                      );
                    },
                  ),
                
                // Cercle intérieur
                Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        DjayeColors.primary,
                        DjayeColors.secondary,
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: DjayeColors.primary.withOpacity(0.3),
                        blurRadius: 15,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: _isListening
                      ? Lottie.network(
                          'https://assets5.lottiefiles.com/packages/lf20_8vcqj3h4.json',
                          width: 80,
                          height: 80,
                        )
                      : Icon(
                          Icons.mic,
                          color: Colors.white,
                          size: 40,
                        ),
                ),
              ],
            ),
          ),
        ),
        
        // Texte de statut
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: _isListening
              ? AnimatedTextKit(
                  animatedTexts: [
                    TyperAnimatedText(
                      'Je vous écoute...',
                      textStyle: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: DjayeColors.primary,
                      ),
                      speed: Duration(milliseconds: 100),
                    ),
                  ],
                  totalRepeatCount: 1,
                  displayFullTextOnTap: true,
                )
              : Text(
                  'Appuyez pour parler',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.grey[600],
                  ),
                ),
        ),
        
        // Texte reconnu
        if (_recognizedText.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
            child: Container(
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    spreadRadius: 0,
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Votre demande',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey[700],
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    _recognizedText,
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.black87,
                    ),
                  ),
                ],
              ),
            ),
          ).animate().fadeIn(duration: 300.ms).slideY(
                begin: 0.2,
                end: 0,
                duration: 300.ms,
                curve: Curves.easeOutQuad,
              ),
        
        // Ou configurez manuellement
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: TextButton.icon(
            icon: Icon(Icons.tune),
            label: Text('Ou configurez manuellement'),
            onPressed: _goToCreationPage,
            style: TextButton.styleFrom(
              foregroundColor: DjayeColors.primary,
            ),
          ),
        ),
        
        // Suggestions
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Suggestions',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[800],
                ),
              ),
              SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _suggestions.map((text) => _buildSuggestionChip(text)).toList(),
              ),
            ],
          ),
        ),
      ],
    );
  }
  
  Widget _buildSuggestionChip(String text) {
    return ActionChip(
      label: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          color: DjayeColors.primary,
        ),
      ),
      backgroundColor: DjayeColors.primary.withOpacity(0.1),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: DjayeColors.primary.withOpacity(0.3),
          width: 1,
        ),
      ),
      onPressed: () {
        if (widget.onRequestComplete != null) {
          widget.onRequestComplete!(text);
        }
      },
    );
  }
}