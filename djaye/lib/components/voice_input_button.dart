import 'package:djaye/components/glassmorphic_container.dart';
import 'package:djaye/providers/theme_constants.dart';
import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:permission_handler/permission_handler.dart';

class VoiceInputButton extends StatefulWidget {
  final Function(String) onVoiceInput;

  const VoiceInputButton({
    Key? key,
    required this.onVoiceInput,
  }) : super(key: key);

  @override
  State<VoiceInputButton> createState() => _VoiceInputButtonState();
}

class _VoiceInputButtonState extends State<VoiceInputButton> with SingleTickerProviderStateMixin {
  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _isListening = false;
  String _text = '';
  late AnimationController _animationController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _initSpeech();
    
    _animationController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 1500),
    );
    
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.2).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeInOut,
      ),
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _initSpeech() async {
    await _speech.initialize(
      onStatus: _onSpeechStatus,
      onError: (error) => print('Erreur de reconnaissance vocale: $error'),
    );
  }

  void _onSpeechStatus(String status) {
    if (status == 'done' && _text.isNotEmpty) {
      widget.onVoiceInput(_text);
      setState(() {
        _isListening = false;
      });
      _animationController.stop();
    }
  }

  Future<void> _listen() async {
    final status = await Permission.microphone.request();
    
    if (status != PermissionStatus.granted) {
      // Permission refusée
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('La permission du microphone est nécessaire pour utiliser cette fonctionnalité'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    
    if (!_isListening) {
      bool available = await _speech.initialize(
        onStatus: _onSpeechStatus,
        onError: (val) => print('Erreur de reconnaissance vocale: $val'),
      );
      
      if (available) {
        setState(() {
          _isListening = true;
          _text = '';
        });
        
        _animationController.repeat(reverse: true);
        
        _speech.listen(
          onResult: (result) {
            setState(() {
              _text = result.recognizedWords;
            });
          },
          localeId: 'fr_FR', // Locale française pour le Bénin
        );
      } else {
        print("La reconnaissance vocale n'est pas disponible sur cet appareil");
      }
    } else {
      setState(() {
        _isListening = false;
      });
      _speech.stop();
      _animationController.stop();
      
      if (_text.isNotEmpty) {
        widget.onVoiceInput(_text);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animationController,
      builder: (context, child) {
        return Transform.scale(
          scale: _isListening ? _pulseAnimation.value : 1.0,
          child: GestureDetector(
            onTap: _listen,
            child: GlassmorphicContainer(
              width: 60,
              height: 60,
              borderRadius: 30,
              blur: 10,
              opacity: 0.1,
              boxShadow: BoxShadow(
                color: _isListening
                    ? DjayeColors.secondary.withOpacity(0.5)
                    : Colors.transparent,
                blurRadius: 15,
                spreadRadius: 2,
              ),
              child: Icon(
                _isListening ? Icons.mic : Icons.mic_none,
                color: _isListening ? DjayeColors.secondary : Theme.of(context).iconTheme.color,
                size: 28,
              ),
            ),
          ),
        );
      },
    );
  }
}
