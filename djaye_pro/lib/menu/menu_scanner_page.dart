import 'dart:io';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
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

  final RegExp _platPriceRegExp = RegExp(r'([\w\s]+)\s+(\d+[,.]\d{2})€?');
  final RegExp _priceOnlyRegExp = RegExp(r'\b\d+[,.]\d{2}\b');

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
    });

    try {
      // Capturer l'image
      _capturedImage = await _cameraController!.takePicture();
      
      // Traitement OCR
      final inputImage = InputImage.fromFilePath(_capturedImage!.path);
      final recognizedText = await _textRecognizer.processImage(inputImage);
      
      // Analyse du texte pour détecter plats et prix
      _analyzeText(recognizedText.text);
      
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

  void _analyzeText(String text) {
    final lines = text.split('\n');
    final plats = <MenuPlat>[];

    // Première passe: chercher les motifs "Plat Prix"
    for (final line in lines) {
      final match = _platPriceRegExp.firstMatch(line);
      if (match != null) {
        final plat = match.group(1)?.trim() ?? '';
        final prix = match.group(2)?.replaceAll(',', '.') ?? '0.00';
        plats.add(MenuPlat(
          nom: plat,
          prix: double.tryParse(prix) ?? 0.0,
        ));
      }
    }

    // Deuxième passe: compléter avec les lignes contenant des prix seuls
    if (plats.isEmpty) {
      for (int i = 0; i < lines.length; i++) {
        if (_priceOnlyRegExp.hasMatch(lines[i])) {
          final prix = _priceOnlyRegExp.stringMatch(lines[i])?.replaceAll(',', '.') ?? '0.00';
          final nom = i > 0 ? lines[i-1] : 'Plat ${i+1}';
          plats.add(MenuPlat(
            nom: nom.trim(),
            prix: double.tryParse(prix) ?? 0.0,
          ));
        }
      }
    }

    setState(() {
      _detectedPlats = plats;
      _editingControllers.addAll(plats.map((p) => TextEditingController(text: p.nom)));
    });
  }

  Future<void> _saveMenuToFirestore() async {
    if (_capturedImage == null || _detectedPlats.isEmpty) return;

    try {
      final storageRef = FirebaseStorage.instance
          .ref()
          .child('menus/${widget.lieuId}/${DateTime.now().millisecondsSinceEpoch}.jpg');
      
      await storageRef.putFile(File(_capturedImage!.path));
      final imageUrl = await storageRef.getDownloadURL();

      final platsData = _detectedPlats.asMap().map((index, plat) => MapEntry(
  index.toString(),
  {
    'nom': _editingControllers[index].text,
    'prix': plat.prix,
    'categorie': _classifyPlat(_editingControllers[index].text), 
  }
));


      await FirebaseFirestore.instance.collection('menus').add({
        'lieuId': widget.lieuId,
        'dateScan': Timestamp.now(),
        'imageUrl': imageUrl,
        'plats': platsData,
        'statut': 'non-verifie', 
      });
      await FirebaseFirestore.instance
  .collection('lieux')
  .doc(widget.lieuId)
  .update({'disponibiliteMenu': 'disponible'});


      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Menu sauvegardé avec succès!')),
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

  if (nom.contains('salade') || nom.contains('soupe') || nom.contains('entrée') || nom.contains('antipasti')) {
    return 'entrée';
  } else if (nom.contains('gâteau') || nom.contains('tarte') || nom.contains('glace') || nom.contains('dessert') || nom.contains('crème') || nom.contains('mousse')) {
    return 'dessert';
  } else {
    return 'plat';
  }
}

  @override
  void dispose() {
    _cameraController?.dispose();
    _textRecognizer.close();
    for (final controller in _editingControllers) {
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
                    const Center(child: CircularProgressIndicator()),
                ],
              ),
            )
          else
            Expanded(
              child: _buildPlatsList(),
            ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: ElevatedButton.icon(
              icon: Icon(_detectedPlats.isEmpty ? Icons.camera_alt : Icons.refresh),
              label: Text(_detectedPlats.isEmpty ? 'Scanner le menu' : 'Nouveau scan'),
              onPressed: _isScanning ? null : _captureAndRecognizeText,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlatsList() {
    return Column(
      children: [
        if (_capturedImage != null)
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.file(
                File(_capturedImage!.path),
                height: 150,
                fit: BoxFit.cover,
              ),
            ),
          ),
        Expanded(
          child: ListView.builder(
            itemCount: _detectedPlats.length,
            itemBuilder: (context, index) {
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _editingControllers[index],
                          decoration: InputDecoration(
                            labelText: 'Plat ${index + 1}',
                            border: const OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Chip(
                        label: Text('${_detectedPlats[index].prix.toStringAsFixed(2)} €'),
                        backgroundColor: Colors.green[100],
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