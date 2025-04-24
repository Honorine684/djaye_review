import 'package:flutter/material.dart';
import 'package:djaye/pages/parcours/parcours_creation_page.dart';
import 'package:djaye/providers/theme_constants.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:flutter_animate/flutter_animate.dart';
import 'package:djaye/ai/services/ai_parcours_service.dart';
import 'package:djaye/pages/parcours/parcours_screen.dart';

class TextSearchPopup extends StatefulWidget {
  final Function? onClose;
  final Function(String)? onSearchComplete;
  
  const TextSearchPopup({
    Key? key,
    this.onClose,
    this.onSearchComplete,
  }) : super(key: key);
  
  @override
  _TextSearchPopupState createState() => _TextSearchPopupState();
}

class _TextSearchPopupState extends State<TextSearchPopup> with SingleTickerProviderStateMixin {
  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _isListening = false;
  final TextEditingController _textController = TextEditingController();
  bool _isInitialized = false;
  late AnimationController _animationController;
  
  
  final AIParcoursService _aiParcoursService = AIParcoursService();
  bool _isGeneratingParcours = false;
  String _generationStatus = '';
  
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
    _initializeSpeech();
  }
  
  @override
  void dispose() {
    _textController.dispose();
    _animationController.dispose();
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
      
      if (_textController.text.isNotEmpty) {
        
        setState(() {});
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
        _isListening = true;
      });
      
      await _speech.listen(
        onResult: (result) {
          setState(() {
            _textController.text = result.recognizedWords;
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
      });
    }
  }
  
  
  Future<void> _processQuery(String query) async {
    if (query.isEmpty) return;
    
    
    if (_isListening) {
      _stopListening();
    }
    
    setState(() {
      _isGeneratingParcours = true;
      _generationStatus = 'Analyse de votre demande...';
    });
    
    try {
      
      await Future.delayed(const Duration(seconds: 1));
      
      setState(() {
        _generationStatus = 'Recherche des lieux adaptés...';
      });
      
      
      await Future.delayed(const Duration(seconds: 1));
      
      setState(() {
        _generationStatus = 'Création de votre parcours personnalisé...';
      });
      
      
      final result = await _aiParcoursService.generateParcoursFromVoiceQuery(query);
      
      if (mounted) {
        setState(() {
          _isGeneratingParcours = false;
          _generationStatus = '';
        });
        
        if (result['success'] == true) {
          
          widget.onClose?.call();
          
          
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => ParcoursScreen(
                parcours: result['parcours'],
              ),
            ),
          );
        } else {
          
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(result['message'] ?? 'Erreur lors de la génération du parcours'),
              backgroundColor: Colors.red,
            ),
          );
          
          
          if (widget.onSearchComplete != null) {
            widget.onSearchComplete!(query);
          }
        }
      }
    } catch (e) {
      print('Erreur lors du traitement de la requête: $e');
      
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
        builder: (context) => ParcoursCreationPage(initialQuery: _textController.text),
      ),
    );
    widget.onClose?.call();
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
                  padding: EdgeInsets.all(24),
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
                  child: _isGeneratingParcours
                      ? _buildGenerationStatus()
                      : _buildSearchContent(),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
  
  
  Widget _buildGenerationStatus() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Génération de votre parcours',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: DjayeColors.primary,
          ),
          textAlign: TextAlign.center,
        ),
        SizedBox(height: 30),
        CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(DjayeColors.primary),
        ),
        SizedBox(height: 20),
        Text(
          _generationStatus,
          style: TextStyle(
            fontSize: 16,
            color: DjayeColors.primary,
          ),
          textAlign: TextAlign.center,
        ),
        SizedBox(height: 30),
        OutlinedButton(
          onPressed: () {
            setState(() {
              _isGeneratingParcours = false;
            });
          },
          style: OutlinedButton.styleFrom(
            padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          ),
          child: Text('Annuler'),
        ),
      ],
    );
  }
  
  
  Widget _buildSearchContent() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Que souhaitez-vous faire aujourd\'hui?',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: DjayeColors.primary,
          ),
          textAlign: TextAlign.center,
        ),
        SizedBox(height: 20),
        
        
        TextField(
          controller: _textController,
          decoration: InputDecoration(
            hintText: 'Décrivez ce que vous recherchez...',
            prefixIcon: Icon(Icons.search),
            suffixIcon: _textController.text.isNotEmpty
                ? IconButton(
                    icon: Icon(Icons.clear),
                    onPressed: () {
                      setState(() {
                        _textController.clear();
                      });
                    },
                  )
                : IconButton(
                    icon: Icon(_isListening ? Icons.mic : Icons.mic_none,
                        color: _isListening ? Colors.red : null),
                    onPressed: _isListening ? _stopListening : _startListening,
                  ),
            filled: true,
            fillColor: Colors.grey.withOpacity(0.1),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: DjayeColors.primary.withOpacity(0.3),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: DjayeColors.primary,
                width: 2,
              ),
            ),
            contentPadding: EdgeInsets.symmetric(vertical: 16, horizontal: 16),
          ),
          maxLines: 3,
          minLines: 1,
          onChanged: (value) {
            setState(() {});
          },
          onSubmitted: (value) {
            if (value.isNotEmpty) {
              _processQuery(value);
            }
          },
        ),
        SizedBox(height: 20),
        
        
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () {
                  widget.onClose?.call();
                },
                style: OutlinedButton.styleFrom(
                  padding: EdgeInsets.symmetric(vertical: 12),
                ),
                child: Text('Annuler'),
              ),
            ),
            SizedBox(width: 12),
            Expanded(
              child: ElevatedButton(
                onPressed: _textController.text.isNotEmpty
                    ? () => _processQuery(_textController.text)
                    : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: DjayeColors.primary,
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(vertical: 12),
                ),
                child: Text('Générer parcours'),
              ),
            ),
          ],
        ),
        SizedBox(height: 16),
        
        
        if (_textController.text.isNotEmpty)
          TextButton.icon(
            onPressed: _goToCreationPage,
            icon: Icon(Icons.tune, size: 16),
            label: Text('Options avancées'),
            style: TextButton.styleFrom(
              foregroundColor: DjayeColors.secondary,
            ),
          ),
        
        SizedBox(height: 16),
        
        
        Text(
          'Suggestions',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Colors.grey[700],
          ),
        ),
        SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: _suggestions.map((text) {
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
                setState(() {
                  _textController.text = text;
                });
              },
            );
          }).toList(),
        ),
      ],
    );
  }
}