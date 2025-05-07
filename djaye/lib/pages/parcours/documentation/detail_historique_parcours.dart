import 'package:djaye/pages/parcours/documentation/documentation_etape.dart';
import 'package:djaye/providers/theme_provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:djaye/providers/theme_constants.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';

class DetailsHistoriqueParcoursPage extends StatefulWidget {
  final Parcours parcours;
  final List<EtapeSuivie> etapesSuivies;
  final ParcoursSuivi parcoursSuivi;
  final Function? onParcoursUpdated; 

  const DetailsHistoriqueParcoursPage({
    Key? key,
    required this.parcoursSuivi,
    required this.parcours,
    required this.etapesSuivies,
    this.onParcoursUpdated,
  }) : super(key: key);

  @override
  _DetailsHistoriqueParcoursPageState createState() =>
      _DetailsHistoriqueParcoursPageState();
}

class _DetailsHistoriqueParcoursPageState
    extends State<DetailsHistoriqueParcoursPage> {
  final ParcoursSuiviService _parcoursSuiviService = ParcoursSuiviService();
  bool _isLoading = false;
  bool _isOwner = false;
  late List<EtapeSuivie> _etapesSuivies;
  late ParcoursSuivi _parcoursSuivi; 

  @override
  void initState() {
    super.initState();
    _etapesSuivies = List.from(widget.etapesSuivies);
    _parcoursSuivi =
        widget.parcoursSuivi; 
    _checkIfOwner();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _refreshParcoursSuiviData();
        _refreshEtapesSuivies();
      }
    });
  }

  Future<void> _refreshParcoursSuiviData() async {
    if (!mounted) return;

    try {
      
      final updatedParcoursSuivi =
          await _parcoursSuiviService.getParcoursSuivi(widget.parcoursSuivi.id);

      if (updatedParcoursSuivi != null && mounted) {
        setState(() {
          _parcoursSuivi = updatedParcoursSuivi;
        });
      }
    } catch (e) {
      print('Erreur lors du rafraîchissement des données du parcours: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('Erreur lors du rafraîchissement des données')));
      }
    }
  }

  void _checkIfOwner() {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser != null && widget.parcoursSuivi.userId == currentUser.uid) {
      setState(() {
        _isOwner = true;
      });
    }
  }

  Future<void> _refreshEtapesSuivies() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final List<EtapeSuivie> updatedEtapes =
          await _parcoursSuiviService.getEtapesSuivies(widget.parcoursSuivi.id);

      if (!mounted) return;

      setState(() {
        _etapesSuivies = updatedEtapes;
        _isLoading = false;
      });
    } catch (e) {
      print('Erreur lors du rafraîchissement des étapes : $e');

      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text('Erreur lors du rafraîchissement des données: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDarkMode = themeProvider.isDarkMode;

    final hasIncompleteEtapes = _etapesSuivies
        .any((etape) => etape.status != EtapeSuivieStatus.completee);

    return WillPopScope(
        onWillPop: () async {
          
          if (widget.onParcoursUpdated != null) {
            widget.onParcoursUpdated!();
          }
          return true; 
        },
        child: Scaffold(
          appBar: AppBar(
            title: Text('Détails du Parcours'),
            backgroundColor:
                isDarkMode ? DjayeColors.darkSurface : DjayeColors.lightSurface,
            foregroundColor:
                isDarkMode ? DjayeColors.lightText : DjayeColors.darkText,
            actions: [
              if (_isOwner && hasIncompleteEtapes)
                IconButton(
                  icon: Icon(Icons.play_circle_filled),
                  onPressed: () {
                    _navigateToParcours();
                  },
                  tooltip: 'Continuer le parcours',
                ),
            ],
          ),
          body: _isLoading
              ? Center(child: CircularProgressIndicator())
              : RefreshIndicator(
                  onRefresh: _refreshEtapesSuivies,
                  child: SingleChildScrollView(
                    padding: EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildParcourHeader(context),
                        SizedBox(height: 24),
                        Text(
                          'Étapes du parcours',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 16),
                        for (var i = 0; i < _etapesSuivies.length; i++)
                          _buildEtapeItem(context, _etapesSuivies[i], i),
                        if (widget.parcoursSuivi.note != null)
                          _buildNoteGlobale(context),
                      ],
                    ),
                  ),
                ),
        ));
  }

  void _navigateToParcours() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
          content: Text('Fonctionnalité de continuation en développement')),
    );
  }

  Widget _buildParcourHeader(BuildContext context) {
    
    bool isPublic = widget.parcoursSuivi.isPublic;

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (widget.parcours.moodColor != null)
                  CircleAvatar(
                    backgroundColor: widget.parcours.moodColor!,
                    child: Icon(
                      Icons.map,
                      color: Colors.white,
                    ),
                  ),
                if (widget.parcours.moodColor == null)
                  CircleAvatar(
                    backgroundColor: DjayeColors.primary,
                    child: Icon(
                      Icons.map,
                      color: Colors.white,
                    ),
                  ),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.parcours.titre,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (widget.parcours.moodTag != null)
                        Container(
                          margin: EdgeInsets.only(top: 4),
                          padding:
                              EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color:
                                widget.parcours.moodColor?.withOpacity(0.1) ??
                                    DjayeColors.primary.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            widget.parcours.moodTag!,
                            style: TextStyle(
                              color: widget.parcours.moodColor ??
                                  DjayeColors.primary,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: 16),
            Text(
              widget.parcours.description,
              style: TextStyle(
                color: Colors.grey[700],
              ),
            ),
            SizedBox(height: 16),
            Divider(),
            SizedBox(height: 8),

            
            if (_isOwner) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(_parcoursSuivi.isPublic ? Icons.public : Icons.lock,
                          size: 20,
                          color: _parcoursSuivi.isPublic
                              ? Colors.green
                              : Colors.grey),
                      SizedBox(width: 8),
                      Text(
                        _parcoursSuivi.isPublic
                            ? 'Parcours public'
                            : 'Parcours privé',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  Switch(
                    value: _parcoursSuivi.isPublic,
                    activeColor: DjayeColors.primary,
                    onChanged: (bool value) async {
                      
                      showDialog(
                        context: context,
                        barrierDismissible: false,
                        builder: (BuildContext context) {
                          return AlertDialog(
                            content: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                CircularProgressIndicator(),
                                SizedBox(width: 16),
                                Text("Mise à jour..."),
                              ],
                            ),
                          );
                        },
                      );

                      try {
                        final success = await _parcoursSuiviService
                            .toggleParcoursPublicStatus(
                          _parcoursSuivi.id,
                          value,
                        );

                        
                        if (Navigator.canPop(context)) {
                          Navigator.of(context).pop();
                        }

                        if (success) {
                          
                          await _refreshParcoursSuiviData();

                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(value
                                  ? 'Parcours rendu public'
                                  : 'Parcours rendu privé'),
                              backgroundColor:
                                  value ? Colors.green : Colors.blue,
                            ),
                          );
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                  'Erreur lors de la mise à jour du statut'),
                              backgroundColor: Colors.red,
                            ),
                          );
                        }
                      } catch (e) {
                        
                        if (Navigator.canPop(context)) {
                          Navigator.of(context).pop();
                        }

                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Erreur: $e'),
                            backgroundColor: Colors.red,
                          ),
                        );
                      }
                    },
                  ),
                ],
              ),
              SizedBox(height: 8),
              Divider(),
              SizedBox(height: 8),
            ],

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildInfoItem(
                  icon: Icons.calendar_today,
                  label: 'Démarré le',
                  value: _formatDate(widget.parcoursSuivi.dateDebut),
                ),
                _buildInfoItem(
                  icon: Icons.flag,
                  label: 'Terminé le',
                  value: widget.parcoursSuivi.dateFin != null
                      ? _formatDate(widget.parcoursSuivi.dateFin!)
                      : 'En cours',
                ),
              ],
            ),
            SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildInfoItem(
                  icon: Icons.route,
                  label: 'Étapes complétées',
                  value:
                      '${widget.parcoursSuivi.etapesCompletees.length}/${widget.parcours.etapes.length}',
                ),
                _buildInfoItem(
                  icon: Icons.account_balance_wallet,
                  label: 'Budget',
                  value: '${widget.parcours.budgetTotal.toInt()} FCFA',
                ),
              ],
            ),
          ],
        ),
      ),
    ).animate().fadeIn(duration: 300.ms).slideY(begin: 0.2, end: 0);
  }

  Widget _buildInfoItem({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Expanded(
      child: Row(
        children: [
          Icon(icon, size: 16, color: Colors.grey[600]),
          SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 11,
                  ),
                ),
                Text(
                  value,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEtapeItem(
      BuildContext context, EtapeSuivie etapeSuivie, int index) {
    Color statusColor;
    IconData statusIcon;
    String statusText;

    switch (etapeSuivie.status) {
      case EtapeSuivieStatus.completee:
        statusColor = Colors.green;
        statusIcon = Icons.check_circle;
        statusText = 'Complétée';
        break;
      case EtapeSuivieStatus.en_cours:
        statusColor = Colors.blue;
        statusIcon = Icons.play_circle_filled;
        statusText = 'En cours';
        break;
      case EtapeSuivieStatus.ignoree:
        statusColor = Colors.orange;
        statusIcon = Icons.skip_next;
        statusText = 'Ignorée';
        break;
      case EtapeSuivieStatus.a_faire:
      default:
        statusColor = Colors.grey;
        statusIcon = Icons.radio_button_unchecked;
        statusText = 'À faire';
        break;
    }

    bool hasMedias = etapeSuivie.medias.isNotEmpty;

    bool canEdit =
        _isOwner && etapeSuivie.status != EtapeSuivieStatus.completee;

    bool canComplete = _isOwner &&
        (etapeSuivie.status == EtapeSuivieStatus.en_cours ||
            etapeSuivie.status == EtapeSuivieStatus.a_faire);

    return Card(
        margin: EdgeInsets.only(bottom: 16),
        elevation: etapeSuivie.status == EtapeSuivieStatus.completee ? 2 : 1,
        color: etapeSuivie.status == EtapeSuivieStatus.completee
            ? Colors.white
            : Colors.grey[100],
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: statusColor.withOpacity(0.5),
            width: etapeSuivie.status == EtapeSuivieStatus.completee ? 2 : 1,
          ),
        ),
        child: ExpansionTile(
          leading: CircleAvatar(
            backgroundColor: statusColor.withOpacity(0.2),
            child: Icon(statusIcon, color: statusColor),
          ),
          title: Text(
            etapeSuivie.titre,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: etapeSuivie.status == EtapeSuivieStatus.completee
                  ? Colors.black87
                  : Colors.grey[700],
            ),
          ),
          subtitle: Row(
            children: [
              Icon(etapeSuivie.icon, size: 12, color: Colors.grey[600]),
              SizedBox(width: 4),
              Expanded(
                child: Text(
                  etapeSuivie.lieu,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[700],
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          trailing: Container(
            padding: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: statusColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              statusText,
              style: TextStyle(
                color: statusColor,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          children: [
            Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_isOwner &&
                      etapeSuivie.status != EtapeSuivieStatus.completee)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16.0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          ElevatedButton.icon(
                            onPressed: () => _documentEtape(etapeSuivie),
                            icon: Icon(Icons.camera_alt, size: 16),
                            label: Text('Documenter'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: DjayeColors.secondary,
                              foregroundColor: Colors.white,
                              padding: EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 8),
                              textStyle: TextStyle(fontSize: 12),
                            ),
                          ),
                          SizedBox(width: 8),
                          if (canComplete)
                            ElevatedButton.icon(
                              onPressed: () => _completeEtape(etapeSuivie),
                              icon: Icon(Icons.check, size: 16),
                              label: Text('Compléter'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.green,
                                foregroundColor: Colors.white,
                                padding: EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 8),
                                textStyle: TextStyle(fontSize: 12),
                              ),
                            ),
                        ],
                      ),
                    ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.location_on,
                          size: 14, color: Colors.grey[700]),
                      SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          etapeSuivie.adresse,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[700],
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 8),
                  if (etapeSuivie.description.isNotEmpty) ...[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.description,
                            size: 14, color: Colors.grey[700]),
                        SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            etapeSuivie.description,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[700],
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 8),
                  ],
                  if (hasMedias) ...[
                    Divider(),
                    SizedBox(height: 8),
                    Text(
                      'Médias',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 8),
                    _buildMediasGrid(context, etapeSuivie.medias),
                  ],
                  if (etapeSuivie.status == EtapeSuivieStatus.completee &&
                      etapeSuivie.rating != null) ...[
                    Divider(),
                    SizedBox(height: 8),
                    Text(
                      'Votre évaluation',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 8),
                    Row(
                      children: [
                        ...List.generate(5, (i) {
                          return Icon(
                            i < (etapeSuivie.rating ?? 0).round()
                                ? Icons.star
                                : Icons.star_border,
                            color: DjayeColors.primary,
                            size: 20,
                          );
                        }),
                        SizedBox(width: 8),
                        Text(
                          '${etapeSuivie.rating}',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: DjayeColors.primary,
                          ),
                        ),
                      ],
                    ),
                    if (etapeSuivie.commentaire != null &&
                        etapeSuivie.commentaire!.isNotEmpty) ...[
                      SizedBox(height: 8),
                      Container(
                        padding: EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.yellow[50],
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.yellow[200]!),
                        ),
                        child: Text(
                          etapeSuivie.commentaire!,
                          style: TextStyle(
                            fontStyle: FontStyle.italic,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ],
                  if (etapeSuivie.dateArrivee != null ||
                      etapeSuivie.dateCompletion != null) ...[
                    Divider(),
                    SizedBox(height: 8),
                    if (etapeSuivie.dateArrivee != null)
                      Row(
                        children: [
                          Icon(Icons.login, size: 14, color: Colors.grey[600]),
                          SizedBox(width: 4),
                          Text(
                            'Arrivée le ${_formatDate(etapeSuivie.dateArrivee!)}',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    if (etapeSuivie.dateCompletion != null) ...[
                      SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(Icons.check, size: 14, color: Colors.grey[600]),
                          SizedBox(width: 4),
                          Text(
                            'Complétée le ${_formatDate(etapeSuivie.dateCompletion!)}',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ],
              ),
            ),
          ],
        ).animate().fadeIn(duration: 300.ms).slideY(
              begin: 0.2,
              end: 0,
              delay: (100 * index).ms,
              duration: 400.ms,
              curve: Curves.easeOutQuad,
            ));
  }

  void _completeEtape(EtapeSuivie etape) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        double rating = 3.0;
        final commentController = TextEditingController();

        return StatefulBuilder(builder: (context, setState) {
          return AlertDialog(
            title: Text('Évaluer cette étape'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Comment avez-vous trouvé cette étape ?'),
                  SizedBox(height: 16),
                  Row(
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
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: Text('Annuler'),
              ),
              ElevatedButton(
                onPressed: () async {
                  Navigator.of(dialogContext).pop();

                  setState(() {
                    _isLoading = true;
                  });

                  try {
                    final success = await _parcoursSuiviService.completerEtape(
                      widget.parcoursSuivi.id,
                      etape.id,
                      rating,
                      commentController.text,
                    );

                    if (success) {
                      if (!mounted) return;

                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Étape complétée avec succès!')),
                      );

                      if (mounted) {
                        await _refreshEtapesSuivies();
                      }
                    } else {
                      if (!mounted) return;

                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                            content: Text(
                                'Erreur lors de la validation de l\'étape')),
                      );
                    }
                  } catch (e) {
                    if (!mounted) return;

                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Erreur: $e')),
                    );
                  } finally {
                    if (mounted) {
                      setState(() {
                        _isLoading = false;
                      });
                    }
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
        });
      },
    );
  }

  void _documentEtape(EtapeSuivie etape) async {
    final parcoursEtape = ParcoursEtape(
      id: etape.parcoursEtapeId,
      titre: etape.titre,
      description: etape.description,
      lieu: etape.lieu,
      adresse: etape.adresse,
      latitude: etape.latitude,
      longitude: etape.longitude,
      prix: etape.prix,
      heure: etape.heure,
      imageUrl: etape.imageUrl,
      tags: etape.tags,
      icon: etape.icon,
    );

    bool needsRefresh = false;

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => DocumentationEtapePage(
          etape: parcoursEtape,
          parcoursSuiviId: widget.parcoursSuivi.id,
          etapeSuivieId: etape.id,
          mediasExistants: etape.medias,
          onMediasUpdated: (medias) {
            needsRefresh = true;
          },
          onTerminer: () {
            Navigator.pop(context);
          },
        ),
      ),
    );

    if (needsRefresh) {
      await _refreshEtapesSuivies();
    }
  }

  Widget _buildMediasGrid(BuildContext context, List<Media> medias) {
    final images = medias.where((m) => m.type == 'image').toList();
    final videos = medias.where((m) => m.type == 'video').toList();
    final notes = medias.where((m) => m.type == 'note').toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (images.isNotEmpty) ...[
          SizedBox(
            height: 100,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: images.length,
              itemBuilder: (context, index) {
                return _buildImageThumbnail(context, images[index]);
              },
            ),
          ),
          SizedBox(height: 12),
        ],
        if (videos.isNotEmpty) ...[
          SizedBox(
            height: 100,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: videos.length,
              itemBuilder: (context, index) {
                return _buildVideoThumbnail(context, videos[index]);
              },
            ),
          ),
          SizedBox(height: 12),
        ],
        if (notes.isNotEmpty)
          for (var note in notes) _buildNoteThumbnail(context, note),
      ],
    );
  }

  Widget _buildImageThumbnail(BuildContext context, Media media) {
    return GestureDetector(
      onTap: () => _showFullScreenMedia(context, media),
      child: Container(
        width: 100,
        height: 100,
        margin: EdgeInsets.only(right: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          image: DecorationImage(
            image: NetworkImage(media.url),
            fit: BoxFit.cover,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 4,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Align(
          alignment: Alignment.bottomRight,
          child: Container(
            padding: EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.6),
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(8),
                bottomRight: Radius.circular(8),
              ),
            ),
            child: Icon(
              Icons.photo,
              color: Colors.white,
              size: 16,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildVideoThumbnail(BuildContext context, Media media) {
    return GestureDetector(
      onTap: () => _showFullScreenMedia(context, media),
      child: Container(
        width: 100,
        height: 100,
        margin: EdgeInsets.only(right: 8),
        decoration: BoxDecoration(
          color: Colors.black,
          borderRadius: BorderRadius.circular(8),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 4,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Icon(
              Icons.play_circle_filled,
              color: Colors.white,
              size: 40,
            ),
            Align(
              alignment: Alignment.bottomRight,
              child: Container(
                padding: EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.6),
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(8),
                    bottomRight: Radius.circular(8),
                  ),
                ),
                child: Icon(
                  Icons.videocam,
                  color: Colors.white,
                  size: 16,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNoteThumbnail(BuildContext context, Media media) {
    return GestureDetector(
      onTap: () => _showFullScreenMedia(context, media),
      child: Container(
        width: double.infinity,
        margin: EdgeInsets.only(bottom: 8),
        padding: EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.yellow[50],
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.yellow[200]!),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.note, size: 16, color: Colors.grey[800]),
                SizedBox(width: 8),
                Text(
                  'Note du ${_formatTime(media.timestamp)}',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                    color: Colors.grey[800],
                  ),
                ),
              ],
            ),
            SizedBox(height: 8),
            Text(
              media.url,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showFullScreenMedia(BuildContext context, Media media) {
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
                    loadingBuilder: (context, child, loadingProgress) {
                      if (loadingProgress == null) return child;
                      return Center(
                        child: CircularProgressIndicator(
                          value: loadingProgress.expectedTotalBytes != null
                              ? loadingProgress.cumulativeBytesLoaded /
                                  loadingProgress.expectedTotalBytes!
                              : null,
                          color: Colors.white,
                        ),
                      );
                    },
                  )
                : media.type == 'video'
                    ? Center(
                        child: Text(
                          'Vidéo (lecteur non disponible)',
                          style: TextStyle(color: Colors.white),
                        ),
                      )
                    : SingleChildScrollView(
                        padding: EdgeInsets.all(24),
                        child: Container(
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: Colors.yellow[100],
                            borderRadius: BorderRadius.circular(16),
                          ),
                          padding: EdgeInsets.all(16),
                          child: Column(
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
                              Text(media.url),
                            ],
                          ),
                        ),
                      ),
          ),
        ),
      ),
    ));
  }

  Widget _buildNoteGlobale(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(top: 24),
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.blue[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.blue[200]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Votre avis sur ce parcours',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.blue[800],
            ),
          ),
          SizedBox(height: 12),
          Row(
            children: [
              Text(
                'Note globale:',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(width: 8),
              ...List.generate(5, (i) {
                return Icon(
                  i < (widget.parcoursSuivi.note ?? 0).round()
                      ? Icons.star
                      : Icons.star_border,
                  color: DjayeColors.primary,
                  size: 24,
                );
              }),
              SizedBox(width: 8),
              Text(
                '${widget.parcoursSuivi.note}',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: DjayeColors.primary,
                ),
              ),
            ],
          ),
          if (widget.parcoursSuivi.commentaire != null &&
              widget.parcoursSuivi.commentaire!.isNotEmpty) ...[
            SizedBox(height: 12),
            Text(
              'Commentaire:',
              style: TextStyle(
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 4),
            Text(
              widget.parcoursSuivi.commentaire!,
              style: TextStyle(
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ],
      ),
    )
        .animate()
        .fadeIn(duration: 400.ms)
        .slideY(begin: 0.2, end: 0, delay: 300.ms);
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} à ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }

  String _formatTime(DateTime date) {
    return '${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }
}
