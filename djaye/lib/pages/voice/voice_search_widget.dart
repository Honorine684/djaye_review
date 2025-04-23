import 'package:djaye/pages/parcours/parcours_creation_page.dart';
import 'package:djaye/providers/theme_constants.dart';
import 'package:flutter/material.dart';
import 'package:siri_wave/siri_wave.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:flutter_animate/flutter_animate.dart';
import 'dart:async';

class VoiceSearchOverlay extends StatefulWidget {
  final Function? onClose;
  final Function(String)? onSearchComplete;
  final int autoStopAfterSeconds;

  const VoiceSearchOverlay({
    Key? key,
    this.onClose,
    this.onSearchComplete,
    this.autoStopAfterSeconds = 6, 
  }) : super(key: key);

  @override
  _VoiceSearchOverlayState createState() => _VoiceSearchOverlayState();
}

class _VoiceSearchOverlayState extends State<VoiceSearchOverlay>
    with SingleTickerProviderStateMixin {
  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _isListening = false;
  String _recognizedText = '';
  bool _isInitialized = false;
  late AnimationController _animationController;
  
  //
  final IOS9SiriWaveformController _siriWaveController = IOS9SiriWaveformController();
  
  
  Timer? _autoStopTimer;
  
  
  DateTime? _lastVoiceActivity;

  
  final double _soundThreshold = 10.0;
  
  
  final double _amplificationFactor = 1.5;
  
  
  bool _activeVoiceDetected = false;

  
  double _pulseScale = 1.0;
  Timer? _pulseTimer;

  final List<String> _suggestions = [
    "J'ai 5000 FCFA pour une sortie à Cotonou",
    "Je veux visiter les musées de Cotonou",
    "Propose-moi une journée à la plage",
    "Où manger bien pour 3000 FCFA ?",
    "Je cherche des activités gratuites ce soir",
  ];

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _animationController.forward();
    
    
    
    _siriWaveController.amplitude = 0.001;
    _siriWaveController.speed = 0.15;
    
    
    _siriWaveController.color1 = DjayeColors.primary;
    _siriWaveController.color2 = DjayeColors.secondary;
    _siriWaveController.color3 = DjayeColors.tertiary;
    
    _initializeSpeech();
  }

  @override
  void dispose() {
    _speech.stop();
    _animationController.dispose();
    _autoStopTimer?.cancel();
    _pulseTimer?.cancel();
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
      if (available) {
        //
        _startListening();
      }
    }
  }

  void _onSpeechStatus(String status) {
    if (mounted) {
      setState(() {
        _isListening = status == 'listening';
        
        
        if (_isListening) {
          
          _siriWaveController.amplitude = 0.02;
          _startPulseAnimation();
        } else {
          
          _siriWaveController.amplitude = 0.001;
          _stopPulseAnimation();
          _activeVoiceDetected = false;
          
          
          _autoStopTimer?.cancel();
          
          
          if (_recognizedText.isNotEmpty && widget.onSearchComplete != null) {
            Future.delayed(const Duration(milliseconds: 500), () {
              widget.onSearchComplete!(_recognizedText);
            });
          }
        }
      });
    }
  }

  void _onSpeechError(dynamic error) {
    if (mounted) {
      setState(() {
        _isListening = false;
        _siriWaveController.amplitude = 0.001;
        _activeVoiceDetected = false;
        _stopPulseAnimation();
        
        
        _autoStopTimer?.cancel();
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur de reconnaissance vocale: $error')),
      );
    }
  }

  
  void _startPulseAnimation() {
    _pulseTimer?.cancel();
    _pulseTimer = Timer.periodic(const Duration(milliseconds: 1000), (timer) {
      if (mounted && _isListening) {
        setState(() {
          _pulseScale = _pulseScale == 1.0 ? 1.05 : 1.0;
        });
      }
    });
  }

  void _stopPulseAnimation() {
    _pulseTimer?.cancel();
    if (mounted) {
      setState(() {
        _pulseScale = 1.0;
      });
    }
  }

  
  void _setupAutoStopTimer() {
    
    _autoStopTimer?.cancel();
    
    
    _autoStopTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_lastVoiceActivity != null) {
        
        final inactivityDuration = DateTime.now().difference(_lastVoiceActivity!).inSeconds;
        
        
        if (inactivityDuration >= widget.autoStopAfterSeconds) {
          _stopListening();
          timer.cancel();
        }
      }
    });
  }

  Future<void> _startListening() async {
    if (!_isInitialized) {
      await _initializeSpeech();
    }

    if (_isInitialized && !_isListening) {
      setState(() {
        _recognizedText = '';
        _isListening = true;
        _lastVoiceActivity = DateTime.now();
        _activeVoiceDetected = false;
      });
      
      
      _setupAutoStopTimer();
      
      
      _startPulseAnimation();

      await _speech.listen(
        onResult: (result) {
          
          setState(() {
            _recognizedText = result.recognizedWords;
            
            
            if (result.recognizedWords.isNotEmpty) {
              _lastVoiceActivity = DateTime.now();
              
              
              if (result.finalResult) {
                _siriWaveController.amplitude = 0.05;
                _activeVoiceDetected = false;
              }
            }
          });
        },
        onSoundLevelChange: (level) {
          if (mounted && _isListening) {
            
            bool isVoiceActive = level > _soundThreshold;
            
            if (isVoiceActive) {
              
              double normalizedLevel = (level / 100).clamp(0.05, 1.0);
              
              
              double amplifiedLevel = (normalizedLevel * _amplificationFactor).clamp(0.05, 1.0);
              
              setState(() {
                _siriWaveController.amplitude = amplifiedLevel;
                _activeVoiceDetected = true;
                _lastVoiceActivity = DateTime.now();
              });
            } else if (_activeVoiceDetected) {
              
              setState(() {
                _siriWaveController.amplitude = 0.02;
                _activeVoiceDetected = false;
              });
            }
          }
        },
        localeId: 'fr_FR',
        listenFor: const Duration(seconds: 30),
        pauseFor: const Duration(seconds: 3),
        listenMode: stt.ListenMode.confirmation,
      );
    }
  }

  void _stopListening() {
    if (_isListening) {
      _speech.stop();
      setState(() {
        _isListening = false;
        _siriWaveController.amplitude = 0.001;
        _activeVoiceDetected = false;
        _stopPulseAnimation();
        
        
        _autoStopTimer?.cancel();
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
    return Material(
      color: Colors.transparent,
      child: Stack(
        children: [
          
          GestureDetector(
            onTap: () {
              widget.onClose?.call();
            },
            child: Container(
              color: Colors.black.withOpacity(0.5),
            ),
          ),

          
          Center(
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.5),
                end: Offset.zero,
              ).animate(CurvedAnimation(
                parent: _animationController,
                curve: Curves.easeOutBack,
              )),
              child: FadeTransition(
                opacity: _animationController,
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 24),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Theme.of(context).scaffoldBackgroundColor,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.2),
                        blurRadius: 20,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Que recherchez-vous aujourd\'hui ?',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: DjayeColors.primary,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _isListening 
                            ? 'Parlez clairement, l\'enregistrement s\'arrêtera après ${widget.autoStopAfterSeconds} secondes d\'inactivité'
                            : 'Appuyez sur le micro pour commencer',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[600],
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 30),

                      
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        height: 120,
                        width: MediaQuery.of(context).size.width * 0.7,
                        transform: Matrix4.identity()..scale(_pulseScale),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(60),
                          border: Border.all(
                            color: _activeVoiceDetected 
                                ? DjayeColors.primary.withOpacity(0.5)
                                : Colors.transparent,
                            width: 2,
                          ),
                        ),
                        child: SiriWaveform.ios9(
                          controller: _siriWaveController,
                          options: IOS9SiriWaveformOptions(
                            height: 120,
                            width: MediaQuery.of(context).size.width * 0.7,
                          ),
                        ),
                      ),

                      
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        height: 6,
                        width: 40,
                        margin: const EdgeInsets.only(top: 10),
                        decoration: BoxDecoration(
                          color: _isListening 
                              ? (_activeVoiceDetected
                                  ? DjayeColors.primary
                                  : DjayeColors.primary.withOpacity(0.3))
                              : Colors.grey.withOpacity(0.3),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),

                      
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        height: _recognizedText.isNotEmpty ? null : 0,
                        margin: const EdgeInsets.symmetric(vertical: 20),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: DjayeColors.lightBackground,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: DjayeColors.primary.withOpacity(0.3),
                            width: 1,
                          ),
                        ),
                        child: Text(
                          _recognizedText.isEmpty
                              ? "Je vous écoute..."
                              : _recognizedText,
                          style: TextStyle(
                            fontSize: 16,
                            color: _recognizedText.isEmpty
                                ? Colors.grey[500]
                                : Colors.black87,
                            fontWeight: _recognizedText.isEmpty
                                ? FontWeight.normal
                                : FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),

                      // Boutons d'action
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          FloatingActionButton(
                            heroTag: "cancel_voice",
                            backgroundColor: Colors.grey[300],
                            onPressed: widget.onClose as void Function()?,
                            child: const Icon(
                              Icons.close,
                              color: Colors.black87,
                            ),
                          ),
                          const SizedBox(width: 20),
                          FloatingActionButton(
                            heroTag: "toggle_voice",
                            backgroundColor: _isListening
                                ? Colors.red
                                : DjayeColors.primary,
                            onPressed: _isListening
                                ? _stopListening
                                : _startListening,
                            child: Icon(
                              _isListening ? Icons.stop : Icons.mic,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // Suggestions
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        alignment: WrapAlignment.center,
                        children: _suggestions
                            .map((text) => _buildSuggestionChip(text))
                            .toList(),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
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
        if (widget.onSearchComplete != null) {
          widget.onSearchComplete!(text);
        }
      },
    );
  }
}