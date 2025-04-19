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
  
  
  final IOS9SiriWaveformController _siriWaveController = IOS9SiriWaveformController();
  
  // Timer pour l'arrêt automatique
  Timer? _autoStopTimer;
  
  // Variable pour suivre la dernière activité vocale
  DateTime? _lastVoiceActivity;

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
    _animationController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 800),
    );
    _animationController.forward();
    
    // Configuration initiale du contrôleur Siri Wave
    _siriWaveController.amplitude = 0.1;
    _siriWaveController.speed = 0.2;
    
    // Personnalisation des couleurs (optionnel)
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
        // Démarrer l'écoute automatiquement dès que le widget est affiché
        _startListening();
      }
    }
  }

  void _onSpeechStatus(String status) {
    if (mounted) {
      setState(() {
        _isListening = status == 'listening';
        
        // Ajuster l'amplitude des ondes en fonction de l'état d'écoute
        if (_isListening) {
          _siriWaveController.amplitude = 0.5;
        } else {
          _siriWaveController.amplitude = 0.01;
          
          // Annuler le timer d'auto-stop si l'écoute s'arrête
          _autoStopTimer?.cancel();
          
          // Lorsque la reconnaissance s'arrête, si on a du texte, on le transmet
          if (_recognizedText.isNotEmpty && widget.onSearchComplete != null) {
            Future.delayed(Duration(milliseconds: 500), () {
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
        _siriWaveController.amplitude = 0.01;
        
        // Annuler le timer d'auto-stop en cas d'erreur
        _autoStopTimer?.cancel();
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur de reconnaissance vocale: $error')),
      );
    }
  }

  // Surveiller l'inactivité vocale
  void _setupAutoStopTimer() {
    // Annuler tout timer existant
    _autoStopTimer?.cancel();
    
    // Démarrer un nouveau timer
    _autoStopTimer = Timer.periodic(Duration(seconds: 1), (timer) {
      if (_lastVoiceActivity != null) {
        // Calculer le temps écoulé depuis la dernière activité vocale
        final inactivityDuration = DateTime.now().difference(_lastVoiceActivity!).inSeconds;
        
        // Si l'inactivité dépasse le seuil, arrêter l'écoute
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
      });
      
      // Configurer le timer d'arrêt automatique
      _setupAutoStopTimer();

      await _speech.listen(
        onResult: (result) {
          // Mettre à jour le texte reconnu
          setState(() {
            _recognizedText = result.recognizedWords;
            
            // Si de nouveaux mots sont détectés, mettre à jour le timestamp d'activité
            if (result.recognizedWords.isNotEmpty) {
              _lastVoiceActivity = DateTime.now();
              
              // Modulation l'amplitude de l'onde en fonction de la confiance ou du niveau sonore
              // Utilisons la valeur de confiance pour les résultats non finaux pour simuler un effet d'amplitude
              double soundLevel = _speech.lastSoundLevel ?? 0;
              double normalizedLevel = (soundLevel / 100).clamp(0.1, 1.0);
              
              // Rendre l'amplitude plus dynamique en fonction du niveau sonore
              _siriWaveController.amplitude = normalizedLevel + 0.2;
              
              // Pour les résultats finaux, réduire l'amplitude
              if (result.finalResult) {
                _siriWaveController.amplitude = 0.1;
              }
            }
          });
        },
        onSoundLevelChange: (level) {
          if (mounted && _isListening) {
            // Normalisation le niveau sonore entre 0 et 1
            double normalizedLevel = (level / 100).clamp(0.1, 1.0);
            _siriWaveController.amplitude = normalizedLevel + 0.2;
            
            // Mettre à jour le timestamp d'activité vocale
            _lastVoiceActivity = DateTime.now();
          }
        },
        localeId: 'fr_FR',
        listenFor: Duration(seconds: 30),
        pauseFor: Duration(seconds: 3),
        listenMode: stt.ListenMode.confirmation,
      );
    }
  }

  void _stopListening() {
    if (_isListening) {
      _speech.stop();
      setState(() {
        _isListening = false;
        _siriWaveController.amplitude = 0.01;
        
        // Annuler le timer d'auto-stop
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
          // Fond semi-transparent
          GestureDetector(
            onTap: () {
              widget.onClose?.call();
            },
            child: Container(
              color: Colors.black.withOpacity(0.5),
            ),
          ),

          // Contenu de la recherche vocale
          Center(
            child: SlideTransition(
              position: Tween<Offset>(
                begin: Offset(0, 0.5),
                end: Offset.zero,
              ).animate(CurvedAnimation(
                parent: _animationController,
                curve: Curves.easeOutBack,
              )),
              child: FadeTransition(
                opacity: _animationController,
                child: Container(
                  margin: EdgeInsets.symmetric(horizontal: 24),
                  padding: EdgeInsets.all(20),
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
                      SizedBox(height: 8),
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
                      SizedBox(height: 30),

                      Container(
                        height: 120,
                        child: SiriWaveform.ios9(
                          controller: _siriWaveController,
                          options: IOS9SiriWaveformOptions(
                            height: 120,
                            width: MediaQuery.of(context).size.width * 0.7,
                          ),
                        ),
                      ),

                      // Affichage du texte reconnu
                      AnimatedContainer(
                        duration: Duration(milliseconds: 300),
                        height: _recognizedText.isNotEmpty ? null : 0,
                        margin: EdgeInsets.symmetric(vertical: 20),
                        padding: EdgeInsets.all(16),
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
                            child: Icon(
                              Icons.close,
                              color: Colors.black87,
                            ),
                          ),
                          SizedBox(width: 20),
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
                      SizedBox(height: 20),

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