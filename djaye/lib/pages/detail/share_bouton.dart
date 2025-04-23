import 'package:flutter/material.dart';

// Version simplifiée des boutons de partage sans dépendance à font_awesome_flutter
class ShareButtons extends StatelessWidget {
  final String evenementId;
  final String nom;
  
  const ShareButtons({Key? key, required this.evenementId, required this.nom}) : super(key: key);
  
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          icon: const Icon(Icons.facebook, color: Colors.blue),
          onPressed: () {
            // Partager sur Facebook
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Partage sur Facebook à implémenter')),
            );
          },
        ),
        IconButton(
          icon: const Icon(Icons.share, color: Colors.lightBlue),
          onPressed: () {
            // Partager sur Twitter
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Partage sur Twitter à implémenter')),
            );
          },
        ),
        IconButton(
          icon: const Icon(Icons.linked_camera, color: Colors.purple),
          onPressed: () {
            // Partager sur Instagram
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Partage sur Instagram à implémenter')),
            );
          },
        ),
        IconButton(
          icon: const Icon(Icons.share, color: Colors.grey),
          onPressed: () {
            // Partage générique
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Partage générique à implémenter')),
            );
          },
        ),
      ],
    );
  }
}