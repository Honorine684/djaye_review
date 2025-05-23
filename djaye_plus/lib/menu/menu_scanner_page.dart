import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:permission_handler/permission_handler.dart';

class OCRMenuScanner extends StatefulWidget {
  final String lieuId;
  
  const OCRMenuScanner({super.key, required this.lieuId});

  @override
  _OCRMenuScannerState createState() => _OCRMenuScannerState();
}

class _OCRMenuScannerState extends State<OCRMenuScanner> {
  CameraController? _cameraController;
  final TextRecognizer _textRecognizer = TextRecognizer();
  bool _isScanning = false;
  XFile? _capturedImage;
  List<MenuPlat> _detectedPlats = [];
  final _editingControllers = <TextEditingController>[];
  final _priceControllers = <TextEditingController>[];

  // Expressions régulières améliorées pour la détection (CFA)
  final RegExp _platPriceRegExp = RegExp(r'(.+?)\s*[\.]*\s*(\d+[,.]?\d{0,3})\s*(?:CFA|FCFA|F)?', multiLine: true);
  final RegExp _priceOnlyRegExp = RegExp(r'\b(\d+[,.]?\d{0,3})\s*(?:CFA|FCFA|F)?\b');
  final RegExp _cleanTextRegExp = RegExp(r'[^\w\s\u00C0-\u017F]'); // Garde les accents français

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  Future<void> _initCamera() async {
    final status = await Permission.camera.request();
    if (status.isGranted) {
      final cameras = await availableCameras();
      _cameraController = CameraController(
        cameras[0],
        ResolutionPreset.high, 
      );
      await _cameraController!.initialize();
      if (mounted) setState(() {});
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Permission camera refusée')),
        );
      }
    }
  }

  Future<void> _captureAndRecognizeText() async {
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      return;
    }

    setState(() {
      _isScanning = true;
      _detectedPlats.clear();
      _editingControllers.clear();
      _priceControllers.clear();
    });

    try {
      // Capturer l'image
      _capturedImage = await _cameraController!.takePicture();
      
      // Traitement OCR
      final inputImage = InputImage.fromFilePath(_capturedImage!.path);
      final recognizedText = await _textRecognizer.processImage(inputImage);
      
      // Analyse du texte pour détecter plats et prix
      _analyzeTextImproved(recognizedText.text);
      
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur: ${e.toString()}')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isScanning = false;
        });
      }
    }
  }

  void _analyzeTextImproved(String text) {
    final lines = text.split('\n').where((line) => line.trim().isNotEmpty).toList();
    final plats = <MenuPlat>[];
    final Set<String> processedLines = {};

    print('Texte détecté: $text'); // Debug

    // Méthode 1: Recherche de motifs "Plat ... Prix" sur la même ligne
    for (final line in lines) {
      if (processedLines.contains(line)) continue;
      
      final matches = _platPriceRegExp.allMatches(line);
      for (final match in matches) {
        final platText = match.group(1)?.trim() ?? '';
        final prixText = match.group(2)?.replaceAll(',', '') ?? '0'; // Enlever virgule pour CFA
        
        if (platText.length > 2 && !_isOnlyPrice(platText)) {
          final platNom = _cleanPlatName(platText);
          final prix = double.tryParse(prixText) ?? 0.0;
          
          if (prix > 0 && platNom.isNotEmpty) {
            plats.add(MenuPlat(nom: platNom, prix: prix));
            processedLines.add(line);
            print('Plat trouvé (méthode 1): $platNom - ${prix.toInt()} CFA'); // Debug
          }
        }
      }
    }

    // Méthode 2: Recherche ligne par ligne (nom puis prix)
    if (plats.length < 3) { // Si peu de résultats, essayer l'autre méthode
      for (int i = 0; i < lines.length - 1; i++) {
        final currentLine = lines[i].trim();
        final nextLine = lines[i + 1].trim();
        
        if (processedLines.contains(currentLine) || processedLines.contains(nextLine)) continue;
        
        // Vérifier si la ligne suivante contient un prix
        final priceMatch = _priceOnlyRegExp.firstMatch(nextLine);
        if (priceMatch != null && !_isOnlyPrice(currentLine) && currentLine.length > 2) {
          final platNom = _cleanPlatName(currentLine);
          final prixText = priceMatch.group(1)?.replaceAll(',', '') ?? '0'; // Enlever virgule pour CFA
          final prix = double.tryParse(prixText) ?? 0.0;
          
          if (prix > 0 && platNom.isNotEmpty) {
            plats.add(MenuPlat(nom: platNom, prix: prix));
            processedLines.add(currentLine);
            processedLines.add(nextLine);
            print('Plat trouvé (méthode 2): $platNom - ${prix.toInt()} CFA'); // Debug
          }
        }
      }
    }

    // Méthode 3: Si toujours peu de résultats, chercher les prix isolés
    if (plats.length < 2) {
      final prices = <double>[];
      final dishNames = <String>[];
      
      for (final line in lines) {
        if (_priceOnlyRegExp.hasMatch(line)) {
          final prixText = _priceOnlyRegExp.firstMatch(line)?.group(1)?.replaceAll(',', '') ?? '0'; // CFA
          final prix = double.tryParse(prixText) ?? 0.0;
          if (prix > 0) prices.add(prix);
        } else if (!_isOnlyPrice(line) && line.trim().length > 2) {
          final cleanName = _cleanPlatName(line);
          if (cleanName.isNotEmpty) dishNames.add(cleanName);
        }
      }
      
      // Associer les noms aux prix (par proximité dans le texte)
      final minLength = prices.length < dishNames.length ? prices.length : dishNames.length;
      for (int i = 0; i < minLength; i++) {
        plats.add(MenuPlat(nom: dishNames[i], prix: prices[i]));
        print('Plat trouvé (méthode 3): ${dishNames[i]} - ${prices[i].toInt()} CFA'); // Debug
      }
    }

    // Supprimer les doublons et trier par prix
    final uniquePlats = <MenuPlat>[];
    final seen = <String>{};
    
    for (final plat in plats) {
      final key = '${plat.nom.toLowerCase()}_${plat.prix}';
      if (!seen.contains(key) && plat.nom.length > 1) {
        uniquePlats.add(plat);
        seen.add(key);
      }
    }
    
    uniquePlats.sort((a, b) => a.prix.compareTo(b.prix));

    setState(() {
      _detectedPlats = uniquePlats;
      _editingControllers.addAll(uniquePlats.map((p) => TextEditingController(text: p.nom)));
      _priceControllers.addAll(uniquePlats.map((p) => TextEditingController(text: p.prix.toInt().toString())));
    });

    print('Total plats détectés: ${_detectedPlats.length}'); // Debug
  }

  String _cleanPlatName(String name) {
    // Nettoyer le nom du plat
    String cleaned = name
        .replaceAll(RegExp(r'^\W+|\W+$'), '') // Enlever la ponctuation au début/fin
        .replaceAll(RegExp(r'\s+'), ' ') // Normaliser les espaces
        .trim();
    
    // Enlever les mots indésirables
    final unwantedWords = ['menu', 'carte', 'prix', 'cfa', 'fcfa', 'franc'];
    for (final word in unwantedWords) {
      cleaned = cleaned.replaceAll(RegExp(word, caseSensitive: false), '').trim();
    }
    
    return cleaned;
  }

  bool _isOnlyPrice(String text) {
    final cleaned = text.replaceAll(RegExp(r'[^\w]'), '');
    return cleaned.isEmpty || _priceOnlyRegExp.hasMatch(text.replaceAll(RegExp(r'[^\d,.\s]'), ''));
  }

  double _getMinimumPrice() {
    if (_detectedPlats.isEmpty) return 0.0;
    
    // Récupérer les prix actuels des contrôleurs
    final prices = <double>[];
    for (int i = 0; i < _priceControllers.length; i++) {
      final prix = double.tryParse(_priceControllers[i].text.replaceAll(',', '')) ?? 0.0;
      if (prix > 0) prices.add(prix);
    }
    
    if (prices.isEmpty) return 0.0;
    
    // Trouver le prix minimum
    double minPrice = prices[0];
    for (final price in prices) {
      if (price < minPrice) {
        minPrice = price;
      }
    }
    
    return minPrice;
  }

  Future<void> _saveMenuToFirestore() async {
    if (_capturedImage == null || _detectedPlats.isEmpty) return;

    try {
      final storageRef = FirebaseStorage.instance
          .ref()
          .child('menus/${widget.lieuId}/${DateTime.now().millisecondsSinceEpoch}.jpg');
      
      await storageRef.putFile(File(_capturedImage!.path));
      final imageUrl = await storageRef.getDownloadURL();

      // Créer les données des plats avec les valeurs éditées
      final platsData = <String, dynamic>{};
      for (int i = 0; i < _detectedPlats.length; i++) {
        final prix = double.tryParse(_priceControllers[i].text.replaceAll(',', '')) ?? 0.0;
        platsData[i.toString()] = {
          'nom': _editingControllers[i].text.trim(),
          'prix': prix.toInt(), // Stocker en entier pour CFA
          'categorie': _classifyPlat(_editingControllers[i].text),
        };
      }

      // Sauvegarder le menu
      await FirebaseFirestore.instance.collection('menus').add({
        'lieuId': widget.lieuId,
        'dateScan': Timestamp.now(),
        'menuImageUrl': imageUrl,
        'plats': platsData,
        'statut': 'non-verifie',
        'nombrePlats': _detectedPlats.length,
      });

      final prixMinimum = _getMinimumPrice();
      
      await FirebaseFirestore.instance
          .collection('lieux')
          .doc(widget.lieuId)
          .update({
            'disponibiliteMenu': 'disponible',
            'prixEntree': prixMinimum.toInt(), // Prix minimum en CFA (entier)
            'derniereScanMenu': Timestamp.now(),
          });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Menu sauvegardé! Prix minimum: ${prixMinimum.toInt()} CFA'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context); 
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur de sauvegarde: ${e.toString()}')),
        );
      }
    }
  }

  String _classifyPlat(String nomPlat) {
    final nom = nomPlat.toLowerCase();

    // Entrées
    if (nom.contains('salade') || nom.contains('soupe') || nom.contains('entrée') || 
        nom.contains('antipasti') || nom.contains('bruschetta') || nom.contains('carpaccio') ||
        nom.contains('velouté') || nom.contains('potage')) {
      return 'entrée';
    } 
    // Desserts
    else if (nom.contains('gâteau') || nom.contains('tarte') || nom.contains('glace') || 
             nom.contains('dessert') || nom.contains('crème') || nom.contains('mousse') ||
             nom.contains('tiramisu') || nom.contains('fondant') || nom.contains('sorbet') ||
             nom.contains('panna cotta') || nom.contains('café gourmand')) {
      return 'dessert';
    } 
    // Plats principaux par défaut
    else {
      return 'plat';
    }
  }

  void _addManualPlat() {
    setState(() {
      _detectedPlats.add(MenuPlat(nom: '', prix: 0.0));
      _editingControllers.add(TextEditingController());
      _priceControllers.add(TextEditingController());
    });
  }

  void _removePlat(int index) {
    setState(() {
      _detectedPlats.removeAt(index);
      _editingControllers[index].dispose();
      _priceControllers[index].dispose();
      _editingControllers.removeAt(index);
      _priceControllers.removeAt(index);
    });
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    _textRecognizer.close();
    for (final controller in _editingControllers) {
      controller.dispose();
    }
    for (final controller in _priceControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Scanner un menu'),
        actions: [
          if (_detectedPlats.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.save),
              onPressed: _saveMenuToFirestore,
              tooltip: 'Sauvegarder le menu',
            ),
        ],
      ),
      body: Column(
        children: [
          if (_detectedPlats.isEmpty)
            Expanded(
              child: Stack(
                children: [
                  CameraPreview(_cameraController!),
                  if (_isScanning)
                    const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          CircularProgressIndicator(),
                          SizedBox(height: 16),
                          Text('Analyse du menu en cours...', style: TextStyle(color: Colors.white)),
                        ],
                      ),
                    ),
                ],
              ),
            )
          else
            Expanded(
              child: _buildPlatsList(),
            ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    icon: Icon(_detectedPlats.isEmpty ? Icons.camera_alt : Icons.refresh,color: Colors.white,),
                    label: Text(_detectedPlats.isEmpty ? 'Scanner le menu' : 'Nouveau scan'),
                    onPressed: _isScanning ? null : _captureAndRecognizeText,
                  ),
                ),
                if (_detectedPlats.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.add,color:Colors.white),
                    label: const Text('Ajouter'),
                    onPressed: _addManualPlat,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlatsList() {
    final prixMinimum = _getMinimumPrice();
    
    return Column(
      children: [
        if (_capturedImage != null)
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.file(
                File(_capturedImage!.path),
                height: 120,
                fit: BoxFit.cover,
              ),
            ),
          ),
        if (prixMinimum > 0)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.symmetric(horizontal: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.green[50],
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.green[200]!),
            ),
            child: Text(
              'Prix minimum détecté: ${prixMinimum.toInt()} CFA',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.green[700],
              ),
              textAlign: TextAlign.center,
            ),
          ),
        const SizedBox(height: 8),
        Expanded(
          child: ListView.builder(
            itemCount: _detectedPlats.length,
            itemBuilder: (context, index) {
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: TextField(
                          controller: _editingControllers[index],
                          decoration: InputDecoration(
                            labelText: 'Nom du plat',
                            border: const OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        flex: 1,
                        child: TextField(
                          controller: _priceControllers[index],
                          decoration: const InputDecoration(
                            labelText: 'Prix',
                            border: OutlineInputBorder(),
                            isDense: true,
                            suffixText: 'CFA',
                          ),
                          keyboardType: TextInputType.number,
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () => _removePlat(index),
                        tooltip: 'Supprimer',
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class MenuPlat {
  String nom;
  double prix;

  MenuPlat({required this.nom, required this.prix});
}