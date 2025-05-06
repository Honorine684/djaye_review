import 'dart:io';
import 'package:flutter/material.dart';
import 'package:djaye/providers/theme_constants.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_animate/flutter_animate.dart';
// import 'package:path_provider/path_provider.dart';
// import 'package:uuid/uuid.dart';

class DocumentationEtapePage extends StatefulWidget {
  final ParcoursEtape etape;
  final String parcoursSuiviId;
  final String etapeSuivieId;
  final List<Media> mediasExistants;
  final Function(List<Media> medias) onMediasUpdated;
  final Function() onTerminer;

  const DocumentationEtapePage({
    Key? key,
    required this.etape,
    required this.parcoursSuiviId,
    required this.etapeSuivieId,
    required this.mediasExistants,
    required this.onMediasUpdated,
    required this.onTerminer,
  }) : super(key: key);

  @override
  _DocumentationEtapePageState createState() => _DocumentationEtapePageState();
}

class _DocumentationEtapePageState extends State<DocumentationEtapePage> {
  final _noteController = TextEditingController();
  List<Media> _medias = [];
  final ParcoursSuiviService _parcoursSuiviService = ParcoursSuiviService();
  bool _isLoading = false;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _medias = List.from(widget.mediasExistants);
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _prendrePhoto() async {
  try {
    
    final ImageSource? source = await showDialog<ImageSource>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('Choisir une source'),
          content: SingleChildScrollView(
            child: ListBody(
              children: <Widget>[
                GestureDetector(
                  child: ListTile(
                    leading: Icon(Icons.photo_camera, color: DjayeColors.primary),
                    title: Text('Appareil photo'),
                    subtitle: Text('Prendre une nouvelle photo'),
                  ),
                  onTap: () {
                    Navigator.of(context).pop(ImageSource.camera);
                  },
                ),
                Divider(),
                GestureDetector(
                  child: ListTile(
                    leading: Icon(Icons.photo_library, color: DjayeColors.secondary),
                    title: Text('Galerie'),
                    subtitle: Text('Choisir depuis votre galerie'),
                  ),
                  onTap: () {
                    Navigator.of(context).pop(ImageSource.gallery);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );

    if (source == null) return;

    setState(() {
      _isLoading = true;
    });

    final picker = ImagePicker();
    final XFile? photo = await picker.pickImage(source: source);

    if (photo != null) {
      final File file = File(photo.path);
      
      final url = await _parcoursSuiviService.ajouterMedia(
        widget.etapeSuivieId,
        file,
        'image',
      );

      if (url != null) {
        setState(() {
          _medias.add(Media(
            type: 'image',
            url: url,
            timestamp: DateTime.now(),
          ));
        });
        
        widget.onMediasUpdated(_medias);
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Photo ajoutée avec succès')),
        );
      }
    }
  } catch (e) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Erreur lors de l\'ajout de la photo: $e')),
    );
  } finally {
    setState(() {
      _isLoading = false;
    });
  }
}

  Future<void> _enregistrerVideo() async {
  try {
    
    final ImageSource? source = await showDialog<ImageSource>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('Choisir une source'),
          content: SingleChildScrollView(
            child: ListBody(
              children: <Widget>[
                GestureDetector(
                  child: ListTile(
                    leading: Icon(Icons.videocam, color: DjayeColors.primary),
                    title: Text('Appareil photo'),
                    subtitle: Text('Enregistrer une nouvelle vidéo'),
                  ),
                  onTap: () {
                    Navigator.of(context).pop(ImageSource.camera);
                  },
                ),
                Divider(),
                GestureDetector(
                  child: ListTile(
                    leading: Icon(Icons.video_library, color: DjayeColors.secondary),
                    title: Text('Galerie'),
                    subtitle: Text('Choisir depuis votre galerie'),
                  ),
                  onTap: () {
                    Navigator.of(context).pop(ImageSource.gallery);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );

    if (source == null) return;

    setState(() {
      _isLoading = true;
    });

    final picker = ImagePicker();
    final XFile? video = await picker.pickVideo(source: source);

    if (video != null) {
      final File file = File(video.path);
      
      final url = await _parcoursSuiviService.ajouterMedia(
        widget.etapeSuivieId,
        file,
        'video',
      );

      if (url != null) {
        setState(() {
          _medias.add(Media(
            type: 'video',
            url: url,
            timestamp: DateTime.now(),
          ));
        });
        
        widget.onMediasUpdated(_medias);
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Vidéo ajoutée avec succès')),
        );
      }
    }
  } catch (e) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Erreur lors de l\'ajout de la vidéo: $e')),
    );
  } finally {
    setState(() {
      _isLoading = false;
    });
  }
}

  Future<void> _ajouterNote() async {
    if (_noteController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Veuillez saisir une note')),
      );
      return;
    }

    try {
      setState(() {
        _isLoading = true;
      });

      final success = await _parcoursSuiviService.ajouterNote(
        widget.etapeSuivieId,
        _noteController.text,
      );

      if (success) {
        setState(() {
          _medias.add(Media(
            type: 'note',
            url: _noteController.text,
            timestamp: DateTime.now(),
          ));
          _noteController.clear();
        });
        
        widget.onMediasUpdated(_medias);
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Note ajoutée avec succès')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur lors de l\'ajout de la note: $e')),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _terminerEtape() async {
    
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        double rating = 3.0;
        final commentController = TextEditingController();
        
        return AlertDialog(
          title: Text('Évaluer "${widget.etape.titre}"'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Comment avez-vous trouvé cette étape ?'),
                SizedBox(height: 16),
                StatefulBuilder(
                  builder: (context, setState) => Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(5, (index) {
                      final starValue = index + 1.0;
                      return IconButton(
                        icon: Icon(
                          starValue <= rating ? Icons.star : Icons.star_border,
                          color: DjayeColors.primary,
                          size: 32,
                        ),
                        onPressed: () {
                          setState(() {
                            rating = starValue;
                          });
                        },
                      );
                    }),
                  ),
                ),
                SizedBox(height: 16),
                TextField(
                  controller: commentController,
                  decoration: InputDecoration(
                    labelText: 'Commentaire (optionnel)',
                    border: OutlineInputBorder(),
                    hintText: 'Partagez votre expérience...',
                  ),
                  maxLines: 3,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text('Annuler'),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.of(context).pop();
                setState(() {
                  _isSubmitting = true;
                });
                
                final success = await _parcoursSuiviService.completerEtape(
                  widget.parcoursSuiviId,
                  widget.etapeSuivieId,
                  rating,
                  commentController.text,
                );
                
                setState(() {
                  _isSubmitting = false;
                });
                
                if (success) {
                  widget.onTerminer();
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Erreur lors de la validation de l\'étape')),
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: DjayeColors.primary,
                foregroundColor: Colors.white,
              ),
              child: Text('Valider'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Documentation : ${widget.etape.titre}'),
        backgroundColor: DjayeColors.primary,
        foregroundColor: Colors.white,
      ),
      body: _isSubmitting
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: DjayeColors.primary),
                  SizedBox(height: 16),
                  Text('Validation de l\'étape...'),
                ],
              ),
            )
          : Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        
                        _buildEtapeInfoCard(),
                        SizedBox(height: 24),
                        
                        
                        Text(
                          'Vos médias',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 12),
                        
                        
                        _medias.isEmpty
                            ? Center(
                                child: Padding(
                                  padding: const EdgeInsets.all(32.0),
                                  child: Text(
                                    'Pas encore de médias pour cette étape. Ajoutez des photos, vidéos ou notes!',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: Colors.grey[600],
                                    ),
                                  ),
                                ),
                              )
                            : _buildMediaGrid(),
                        
                        SizedBox(height: 24),
                        
                        
                        Text(
                          'Ajouter une note',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 12),
                        
                        TextField(
                          controller: _noteController,
                          decoration: InputDecoration(
                            hintText: 'Écrivez vos impressions, conseils...',
                            border: OutlineInputBorder(),
                            suffixIcon: IconButton(
                              icon: Icon(Icons.send),
                              onPressed: _isLoading ? null : _ajouterNote,
                            ),
                          ),
                          maxLines: 3,
                        ),
                      ],
                    ),
                  ),
                ),
                
                
                _buildBottomActionBar(),
              ],
            ),
    );
  }

  Widget _buildEtapeInfoCard() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: DjayeColors.primary,
                  child: Icon(widget.etape.icon ?? Icons.place, color: Colors.white),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.etape.titre,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        widget.etape.lieu,
                        style: TextStyle(
                          color: Colors.grey[700],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: 12),
            Row(
              children: [
                Icon(Icons.location_on, size: 16, color: Colors.grey[600]),
                SizedBox(width: 4),
                Expanded(
                  child: Text(
                    widget.etape.adresse,
                    style: TextStyle(color: Colors.grey[700]),
                  ),
                ),
              ],
            ),
            if (widget.etape.description.isNotEmpty) ...[
              SizedBox(height: 8),
              Text(
                widget.etape.description,
                style: TextStyle(
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ],
        ),
      ),
    ).animate().fadeIn(duration: 300.ms).slideY(begin: 0.2, end: 0);
  }

  Widget _buildMediaGrid() {
    return GridView.builder(
      shrinkWrap: true,
      physics: NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 1,
      ),
      itemCount: _medias.length,
      itemBuilder: (context, index) {
        final media = _medias[index];
        
        if (media.type == 'note') {
          return _buildNoteItem(media);
        } else if (media.type == 'image') {
          return _buildImageItem(media);
        } else if (media.type == 'video') {
          return _buildVideoItem(media);
        }
        
        return Container();
      },
    );
  }

  Widget _buildNoteItem(Media media) {
    return Card(
      color: Colors.yellow[100],
      child: Padding(
        padding: EdgeInsets.all(8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.note, size: 16, color: Colors.grey[800]),
                SizedBox(width: 4),
                Text(
                  'Note',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.grey[800],
                  ),
                ),
                Spacer(),
                Text(
                  _formatDate(media.timestamp),
                  style: TextStyle(
                    fontSize: 10,
                    color: Colors.grey[700],
                  ),
                ),
              ],
            ),
            Divider(),
            Expanded(
              child: SingleChildScrollView(
                child: Text(
                  media.url,
                  style: TextStyle(fontSize: 12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImageItem(Media media) {
    return GestureDetector(
      onTap: () => _showFullScreenMedia(media),
      child: Card(
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.network(
              media.url,
              fit: BoxFit.cover,
              loadingBuilder: (context, child, loadingProgress) {
                if (loadingProgress == null) return child;
                return Center(
                  child: CircularProgressIndicator(
                    value: loadingProgress.expectedTotalBytes != null
                        ? loadingProgress.cumulativeBytesLoaded /
                            loadingProgress.expectedTotalBytes!
                        : null,
                  ),
                );
              },
              errorBuilder: (context, error, stackTrace) {
                return Center(
                  child: Icon(Icons.error, color: Colors.red),
                );
              },
            ),
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withOpacity(0.7),
                    ],
                  ),
                ),
                child: Text(
                  _formatDate(media.timestamp),
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                  ),
                ),
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: Container(
                padding: EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.6),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.photo,
                  color: Colors.white,
                  size: 14,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVideoItem(Media media) {
    return GestureDetector(
      onTap: () => _showFullScreenMedia(media),
      child: Card(
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Container(
              color: Colors.black,
              child: Center(
                child: Icon(
                  Icons.play_circle_filled,
                  color: Colors.white70,
                  size: 48,
                ),
              ),
            ),
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withOpacity(0.7),
                    ],
                  ),
                ),
                child: Text(
                  _formatDate(media.timestamp),
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                  ),
                ),
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: Container(
                padding: EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.6),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.videocam,
                  color: Colors.white,
                  size: 14,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showFullScreenMedia(Media media) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (context) => Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.black,
          foregroundColor: Colors.white,
          title: Text(media.type.toUpperCase()),
        ),
        body: Container(
          color: Colors.black,
          child: Center(
            child: media.type == 'image'
                ? Image.network(
                    media.url,
                    fit: BoxFit.contain,
                  )
                : media.type == 'video'
                    ? Center(
                        child: Text(
                          'Lecteur vidéo non disponible',
                          style: TextStyle(color: Colors.white),
                        ),
                      )
                    : SingleChildScrollView(
                        padding: EdgeInsets.all(24),
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.yellow[100],
                            borderRadius: BorderRadius.circular(16),
                          ),
                          padding: EdgeInsets.all(16),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(Icons.note),
                                  SizedBox(width: 8),
                                  Text(
                                    'Note du ${_formatDate(media.timestamp)}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                              SizedBox(height: 16),
                              Text(
                                media.url,
                                style: TextStyle(fontSize: 16),
                              ),
                            ],
                          ),
                        ),
                      ),
          ),
        ),
      ),
    ));
  }

  Widget _buildBottomActionBar() {
  return Container(
    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    decoration: BoxDecoration(
      color: Colors.white,
      boxShadow: [
        BoxShadow(
          color: Colors.black.withOpacity(0.05),
          blurRadius: 10,
          offset: Offset(0, -5),
        ),
      ],
    ),
    child: SafeArea(
      child: Row(
        children: [
          Expanded(
            child: ElevatedButton.icon(
              onPressed: _isLoading ? null : _prendrePhoto,
              icon: Icon(Icons.add_photo_alternate),
              label: Text('Photo'),
              style: ElevatedButton.styleFrom(
                backgroundColor: DjayeColors.primary,
                foregroundColor: Colors.white,
                padding: EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
          SizedBox(width: 8),
          Expanded(
            child: ElevatedButton.icon(
              onPressed: _isLoading ? null : _enregistrerVideo,
              icon: Icon(Icons.video_library),
              label: Text('Vidéo'),
              style: ElevatedButton.styleFrom(
                backgroundColor: DjayeColors.secondary,
                foregroundColor: Colors.white,
                padding: EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
          SizedBox(width: 8),
          FloatingActionButton(
            onPressed: _isLoading ? null : _terminerEtape,
            backgroundColor: Colors.green,
            child: Icon(Icons.check, color: Colors.white),
            tooltip: 'Terminer cette étape',
          ),
        ],
      ),
    ),
  );
}

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }
}