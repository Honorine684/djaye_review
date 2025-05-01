import 'package:flutter/material.dart';

class EnhancedUserGuideScreen extends StatelessWidget {
  const EnhancedUserGuideScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.deepPurple[50],
      appBar: AppBar(
        title: const Text('Guide Visuel'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.help_outline),
            onPressed: () => _showQuickHelp(context),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _buildFeatureSection(
              context,
              title: "🎤 Saisie Vocale",
              description: "Parlez pour créer votre activité en 3 étapes :",
              screenshot: "assets/guides/voice_input.jpg", 
              steps: [
                "1. Appuyez longuement sur le micro",
                "2. Dites ce que vous souhaitez faire",
                "3. Validez la transcription",
              ],
              annotations: [
                AnnotationCircle(top: 0.2, left: 0.5, note: "Maintenez pressé"),
                AnnotationCircle(top: 0.7, left: 0.3, note: "Visualisation en temps réel"),
              ],
            ),

            _buildFeatureSection(
              context,
              title: "📍 Sélection de Localisation",
              description: "Choisissez où vous voulez sortir :",
              screenshot: "assets/guides/location_picker.jpg",
              steps: [
                "1. Appuyez sur la barre de recherche",
                "2. Sélectionnez 'Ma position' ou une ville",
                "3. Affinez avec le rayon de recherche",
              ],
              annotations: [
                AnnotationCircle(top: 0.15, left: 0.8, note: "Rayon personnalisable"),
              ],
              isReversed: true,
            ),

            _buildImageComparison(
              beforeImage: "assets/guides/search_empty.jpg",
              afterImage: "assets/guides/search_results.jpg",
              title: "🔍 Recherche IA",
              description: "Avant/Après la génération de suggestions",
            ),


            _buildSwipeTutorial(
              title: "🔄 Navigation entre étapes",
              description: "Parcourez votre itinéraire :",
              instructions: "Swipez pour voir les différentes étapes \n de votre sortie",
              screenshots: [
                "assets/guides/step1.jpg",
                "assets/guides/step2.jpg",
                "assets/guides/step3.jpg",
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFeatureSection(BuildContext context,{
    required String title,
    required String description,
    required String screenshot,
    required List<String> steps,
    List<AnnotationCircle> annotations = const [],
    bool isReversed = false,
  }) {
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 24),
        Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Text(description, style: TextStyle(fontSize: 16, color: Colors.grey[700])),
        const SizedBox(height: 16),
        
        if (isReversed) ...[
          _buildStepsList(steps),
          const SizedBox(height: 16),
        ],
        
        Stack(
          alignment: Alignment.center,
          children: [
            Container(
              height: 250,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.asset(
                  screenshot,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    color: Colors.grey[200],
                    child: const Center(child: Icon(Icons.photo, size: 50)),
                  ),
                ),
              ),
            ),
            ...annotations.map((annotation) => Positioned(
              top: annotation.top * 250,
              left: annotation.left * MediaQuery.of(context).size.width * 0.8,
              child: _buildAnnotation(annotation.note),
            )),
          ],
        ),
        
        if (!isReversed) ...[
          const SizedBox(height: 16),
          _buildStepsList(steps),
        ],
        
        const SizedBox(height: 24),
        const Divider(height: 1),
      ],
    );
  }

  Widget _buildStepsList(List<String> steps) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: steps.map((step) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(width: 8),
            Text("•", style: TextStyle(fontSize: 20, color: Colors.deepPurple[300])),
            const SizedBox(width: 12),
            Expanded(child: Text(step, style: const TextStyle(fontSize: 16))),
          ],
        ),
      )).toList(),
    );
  }

  Widget _buildAnnotation(String text) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.orangeAccent.withOpacity(0.9),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(text, style: const TextStyle(color: Colors.white, fontSize: 12)),
    );
  }

  Widget _buildImageComparison({
    required String beforeImage,
    required String afterImage,
    required String title,
    required String description,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 24),
        Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Text(description, style: TextStyle(fontSize: 16, color: Colors.grey[700])),
        const SizedBox(height: 16),
        
        Row(
          children: [
            Expanded(
              child: Column(
                children: [
                  const Text("Avant", style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Container(
                    height: 180,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.grey[300]!),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.asset(
                        beforeImage,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          color: Colors.grey[200],
                          child: const Center(child: Icon(Icons.photo, size: 40)),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                children: [
                  const Text("Après", style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Container(
                    height: 180,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.grey[300]!),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.asset(
                        afterImage,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          color: Colors.grey[200],
                          child: const Center(child: Icon(Icons.photo, size: 40)),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        const Divider(height: 1),
      ],
    );
  }

  Widget _buildSwipeTutorial({
    required String title,
    required String description,
    required String instructions,
    required List<String> screenshots,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 24),
        Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Text(description, style: TextStyle(fontSize: 16, color: Colors.grey[700])),
        const SizedBox(height: 16),
        
        SizedBox(
          height: 200,
          child: PageView.builder(
            itemCount: screenshots.length,
            itemBuilder: (context, index) {
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 6,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.asset(
                      screenshots[index],
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        color: Colors.grey[200],
                        child: Center(
                          child: Text(
                            "Étape ${index + 1}",
                            style: TextStyle(color: Colors.grey[500]),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        
        const SizedBox(height: 16),
        Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.deepPurple.withOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.swipe, size: 20),
                const SizedBox(width: 8),
                Text(instructions),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        const Divider(height: 1),
      ],
    );
  }

  void _showQuickHelp(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text("Aide Rapide", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            _buildHelpItem(Icons.touch_app, "Appuyez sur les images pour zoomer"),
            _buildHelpItem(Icons.swipe, "Swipez pour voir plus d'exemples"),
            _buildHelpItem(Icons.info_outline, "Les cercles oranges montrent les \néléments clés"),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("J'ai compris"),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHelpItem(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 20),
          const SizedBox(width: 16),
          Text(text,style: TextStyle(fontSize: 15),),
        ],
      ),
    );
  }
}

class AnnotationCircle {
  final double top;
  final double left;
  final String note;

  AnnotationCircle({required this.top, required this.left, required this.note});
}