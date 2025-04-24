import 'package:flutter/material.dart';
import 'package:djaye/pages/parcours/parcours_creation_page.dart';
import 'package:djaye/providers/theme_constants.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:flutter_animate/flutter_animate.dart';

class VocalSearchPopup extends StatefulWidget {
  final Function? onClose;
  final Function(String)? onSearchComplete;
  
  const VocalSearchPopup({
    Key? key,
    this.onClose,
    this.onSearchComplete,
  }) : super(key: key);
  
  @override
  _VocalSearchPopupState createState() => _VocalSearchPopupState();
}

class _VocalSearchPopupState extends State<VocalSearchPopup> with SingleTickerProviderStateMixin {
  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _isListening = false;
  String _recognizedText = '';
  bool _isInitialized = false;
  late AnimationController _animationController;
  
  final List<String> _suggestions = [
    "Restaurant à Cotonou",
    "Bar ambiance à Fidjrossè",
    "Plage Obama",
    "Musée Fondation Zinsou",
    "Expositions à voir ce week-end",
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
      
      
      if (_recognizedText.isNotEmpty && widget.onSearchComplete != null) {
        widget.onSearchComplete!(_recognizedText);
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
      });
    }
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
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Que recherchez-vous ?',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      SizedBox(height: 8),
                      Text(
                        _isListening ? 'Je vous écoute...' : 'Appuyez sur le micro pour commencer',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[600],
                        ),
                        textAlign: TextAlign.center,
                      ),
                      SizedBox(height: 30),
                      
                      
                      AnimatedContainer(
                        duration: Duration(milliseconds: 300),
                        width: _isListening ? 120 : 80,
                        height: _isListening ? 120 : 80,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: _isListening 
                                ? [Colors.red, Colors.redAccent]
                                : [Theme.of(context).colorScheme.primary, Theme.of(context).colorScheme.secondary],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: _isListening
                                ? Colors.red.withOpacity(0.5)
                                : Theme.of(context).colorScheme.primary.withOpacity(0.5),
                              blurRadius: 10,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: IconButton(
                          icon: Icon(
                            _isListening ? Icons.mic : Icons.mic_none,
                            color: Colors.white,
                            size: _isListening ? 40 : 30,
                          ),
                          onPressed: _isListening ? _stopListening : _startListening,
                        ),
                      ),
                      
                      
                      AnimatedContainer(
                        duration: Duration(milliseconds: 300),
                        height: _recognizedText.isNotEmpty ? null : 0,
                        margin: EdgeInsets.symmetric(vertical: 20),
                        padding: EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Theme.of(context).colorScheme.primary.withOpacity(0.3),
                            width: 1,
                          ),
                        ),
                        child: Text(
                          _recognizedText,
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.black87,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                      
                      SizedBox(height: 15),
                      
                      
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          ElevatedButton.icon(
                            icon: Icon(Icons.search),
                            label: Text('Rechercher'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Theme.of(context).colorScheme.primary,
                              foregroundColor: Colors.white,
                              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            ),
                            onPressed: _recognizedText.isNotEmpty 
                                ? () {
                                    if (widget.onSearchComplete != null) {
                                      widget.onSearchComplete!(_recognizedText);
                                    }
                                  }
                                : null,
                          ),
                          SizedBox(width: 12),
                          OutlinedButton(
                            onPressed: () {
                              widget.onClose?.call();
                            },
                            style: OutlinedButton.styleFrom(
                              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            ),
                            child: Text('Annuler'),
                          ),
                        ],
                      ),
                      
                      SizedBox(height: 20),
                      
                      
                      Text(
                        'Suggestions',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.grey[700],
                        ),
                      ),
                      SizedBox(height: 10),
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
                                color: Theme.of(context).colorScheme.primary,
                              ),
                            ),
                            backgroundColor: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                              side: BorderSide(
                                color: Theme.of(context).colorScheme.primary.withOpacity(0.3),
                                width: 1,
                              ),
                            ),
                            onPressed: () {
                              if (widget.onSearchComplete != null) {
                                widget.onSearchComplete!(text);
                              }
                            },
                          );
                        }).toList(),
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
}