import 'package:djaye/pages/parcours/parcours_creation_page.dart';
import 'package:djaye/providers/theme_constants.dart';
import 'package:flutter/material.dart';
import 'package:siri_wave/siri_wave.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:flutter_animate/flutter_animate.dart';
import 'dart:async';
import 'package:djaye/ai/services/ai_parcours_service.dart';
import 'package:djaye/pages/parcours/parcours_screen.dart'; 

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
  
  // Service AI pour générer des parcours
  final AIParcoursService _aiParcoursService = AIParcoursService();
  bool _isGeneratingParcours = false;
  String _generationStatus = '';
  
  // Contrôleur pour l'animation Siri Wave
  final IOS9SiriWaveformController _siriWaveController = IOS9SiriWaveformController();
  
  // Timer pour l'arrêt automatique
  Timer? _autoStopTimer;
  
  // Variable pour suivre la dernière activité vocale
  DateTime? _lastVoiceActivity;

  // Seuil minimum de niveau sonore pour considérer qu'il y a du son
  final double _soundThreshold = 10.0;
  
  // Valeur pour amplifier la réaction aux sons
  final double _amplificationFactor = 1.5;
  
  // Indicateur visuel d'activité vocale
  bool _activeVoiceDetected = false;

  // Variables pour l'animation pulsante d'état actif
  double _pulseScale = 1.0;
  Timer? _pulseTimer;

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
      duration: const Duration(milliseconds: 800),
    );
    _animationController.forward();
    
    // Configuration initiale du contrôleur Siri Wave
    // Amplitude presque nulle au repos pour éviter les vagues quand il n'y a pas de son
    _siriWaveController.amplitude = 0.001;
    _siriWaveController.speed = 0.15;
    
    // Personnalisation des couleurs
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
          // Amplitude très faible mais pas nulle quand on écoute mais qu'il n'y a pas de son
          _siriWaveController.amplitude = 0.02;
          _startPulseAnimation();
        } else {
          // Amplitude nulle quand on n'écoute pas
          _siriWaveController.amplitude = 0.001;
          _stopPulseAnimation();
          _activeVoiceDetected = false;
          
          // Annuler le timer d'auto-stop si l'écoute s'arrête
          _autoStopTimer?.cancel();
          
          // Lorsque la reconnaissance s'arrête, si on a du texte, on le transmet
          if (_recognizedText.isNotEmpty) {
            Future.delayed(const Duration(milliseconds: 500), () {
              _processVoiceQuery(_recognizedText);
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
        
        // Annuler le timer d'auto-stop en cas d'erreur
        _autoStopTimer?.cancel();
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur de reconnaissance vocale: $error')),
      );
    }
  }

  // Animation pulsante pour indiquer l'activité d'écoute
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

  // Surveiller l'inactivité vocale
  void _setupAutoStopTimer() {
    // Annuler tout timer existant
    _autoStopTimer?.cancel();
    
    // Démarrer un nouveau timer
    _autoStopTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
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
        _activeVoiceDetected = false;
      });
      
      // Configurer le timer d'arrêt automatique
      _setupAutoStopTimer();
      
      // Démarrer l'animation pulsante
      _startPulseAnimation();

      await _speech.listen(
        onResult: (result) {
          // Mettre à jour le texte reconnu
          setState(() {
            _recognizedText = result.recognizedWords;
            
            // Si de nouveaux mots sont détectés, mettre à jour le timestamp d'activité
            if (result.recognizedWords.isNotEmpty) {
              _lastVoiceActivity = DateTime.now();
              
              // Pour les résultats finaux, réduire l'amplitude mais pas complètement
              if (result.finalResult) {
                _siriWaveController.amplitude = 0.05;
                _activeVoiceDetected = false;
              }
            }
          });
        },
        onSoundLevelChange: (level) {
          if (mounted && _isListening) {
            // Vérifier si le niveau sonore dépasse le seuil minimal
            bool isVoiceActive = level > _soundThreshold;
            
            if (isVoiceActive) {
              // Normalisation du niveau sonore entre 0 et 1, avec amplification
              double normalizedLevel = (level / 100).clamp(0.05, 1.0);
              
              // Amplifier la réponse pour une réaction plus visible
              double amplifiedLevel = (normalizedLevel * _amplificationFactor).clamp(0.05, 1.0);
              
              setState(() {
                _siriWaveController.amplitude = amplifiedLevel;
                _activeVoiceDetected = true;
                _lastVoiceActivity = DateTime.now();
              });
            } else if (_activeVoiceDetected) {
              // Si la voix s'arrête, réduire progressivement l'amplitude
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
        
        // Annuler le timer d'auto-stop
        _autoStopTimer?.cancel();
      });
    }
  }

  // Nouvelle méthode pour traiter la requête vocale et générer un parcours
  Future<void> _processVoiceQuery(String query) async {
    if (query.isEmpty) return;
    
    // Arrêter l'écoute si elle est toujours active
    if (_isListening) {
      _stopListening();
    }
    
    setState(() {
      _isGeneratingParcours = true;
      _generationStatus = 'Analyse de votre demande...';
    });
    
    try {
      // Délai pour montrer la phase d'analyse
      await Future.delayed(const Duration(seconds: 1));
      
      setState(() {
        _generationStatus = 'Recherche des lieux adaptés...';
      });
      
      // Délai pour montrer la phase de recherche
      await Future.delayed(const Duration(seconds: 1));
      
      setState(() {
        _generationStatus = 'Création de votre parcours personnalisé...';
      });
      
      // Appel au service d'IA pour générer le parcours
      final result = await _aiParcoursService.generateParcoursFromVoiceQuery(query);
      
      if (mounted) {
        setState(() {
          _isGeneratingParcours = false;
          _generationStatus = '';
        });
        
        if (result['success'] == true) {
          // Fermer la boîte de dialogue
          widget.onClose?.call();
          
          // Naviguer vers l'écran du parcours
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => ParcoursScreen(
                parcours: result['parcours'],
              ),
            ),
          );
        } else {
          // En cas d'échec, afficher un message d'erreur
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(result['message'] ?? 'Erreur lors de la génération du parcours'),
              backgroundColor: Colors.red,
            ),
          );
          
          // Appeler la fonction de callback originale si elle existe
          if (widget.onSearchComplete != null) {
            widget.onSearchComplete!(query);
          }
        }
      }
    } catch (e) {
      print('Erreur lors du traitement de la requête vocale: $e');
      
      if (mounted) {
        setState(() {
          _isGeneratingParcours = false;
          _generationStatus = '';
        });
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Une erreur est survenue: $e'),
            backgroundColor: Colors.red,
          ),
        );
        
        // Appeler la fonction de callback originale en cas d'erreur
        if (widget.onSearchComplete != null) {
          widget.onSearchComplete!(query);
        }
      }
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
                            : _isGeneratingParcours 
                              ? 'Génération de votre parcours en cours...'
                              : 'Appuyez sur le micro pour commencer',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[600],
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 30),

                      // Siri Wave ou indicateur de chargement
                      _isGeneratingParcours
                          ? _buildGenerationStatus()
                          : _buildWaveAnimation(),

                      // Affichage du texte reconnu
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
                                : _isGeneratingParcours
                                    ? Colors.grey
                                    : DjayeColors.primary,
                            onPressed: _isGeneratingParcours
                                ? null
                                : (_isListening ? _stopListening : _startListening),
                            child: Icon(
                              _isListening 
                                  ? Icons.stop 
                                  : _isGeneratingParcours 
                                      ? Icons.hourglass_empty
                                      : Icons.mic,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // Suggestions
                      if (!_isGeneratingParcours)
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

  // Widget d'animation des vagues
  Widget _buildWaveAnimation() {
    return Column(
      children: [
        // Animation Siri Wave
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

        // Indicateur visuel d'état (écoute active/inactive)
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
      ],
    );
  }

  // Widget pour l'état de génération du parcours
  Widget _buildGenerationStatus() {
    return Column(
      children: [
        SizedBox(
          height: 120,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(DjayeColors.primary),
              ),
              SizedBox(height: 20),
              Text(
                _generationStatus,
                style: TextStyle(
                  color: DjayeColors.primary,
                  fontWeight: FontWeight.w500,
                ),
                textAlign: TextAlign.center,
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
      onPressed: () => _processVoiceQuery(text),
    );
  }
}