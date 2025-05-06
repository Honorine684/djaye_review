import 'dart:io';

import 'package:flutter/material.dart';
import 'package:djaye/providers/theme_constants.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';
import 'package:djaye_shared_services/src/models/parcours_suivi_model.dart';
import 'package:timeago/timeago.dart' as timeago;
import 'package:flutter_animate/flutter_animate.dart';

class HistoriqueParcoursPage extends StatefulWidget {
  const HistoriqueParcoursPage({Key? key}) : super(key: key);

  @override
  _HistoriqueParcoursPageState createState() => _HistoriqueParcoursPageState();
}

class _HistoriqueParcoursPageState extends State<HistoriqueParcoursPage> {
  final ParcoursSuiviService _parcoursSuiviService = ParcoursSuiviService();
  final ParcoursService _parcoursService = ParcoursService();
  bool _isLoading = true;
  List<Map<String, dynamic>> _historiqueItems = [];

  @override
  void initState() {
    super.initState();
    _chargerHistorique();
  }

  Future<void> _chargerHistorique() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final parcoursSuivis =
          await _parcoursSuiviService.getHistoriqueParcours();

      List<Map<String, dynamic>> items = [];

      for (var parcoursSuivi in parcoursSuivis) {
        // Au lieu d'essayer de récupérer le parcours original, utiliser directement
        // les données que nous avons dans ParcoursSuivi
        try {
          // Récupérer les étapes suivies pour ce parcours
          final etapesSuivies =
              await _parcoursSuiviService.getEtapesSuivies(parcoursSuivi.id);

          // Créer un objet Parcours à partir des données que nous avons
          // Noter: c'est une reconstruction simplifiée du parcours original
          final parcoursReconstruit =
              await _reconstruireParcours(parcoursSuivi, etapesSuivies);

          if (parcoursReconstruit != null) {
            items.add({
              'parcoursSuivi': parcoursSuivi,
              'parcours': parcoursReconstruit,
              'etapesSuivies': etapesSuivies,
              'etapesCompletees': etapesSuivies
                  .where((e) => e.status == EtapeSuivieStatus.completee)
                  .length,
              'totalEtapes': etapesSuivies.length,
            });
          }
        } catch (e) {
          print('Erreur pour le parcours ${parcoursSuivi.id}: $e');
          // Continuer avec le prochain parcours
        }
      }

      setState(() {
        _historiqueItems = items;
        _isLoading = false;
      });
    } catch (e) {
      print('Erreur lors du chargement de l\'historique: $e');
      setState(() {
        _isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur lors du chargement de l\'historique')),
      );
    }
  }

  Future<Parcours?> _reconstruireParcours(
      ParcoursSuivi parcoursSuivi, List<EtapeSuivie> etapesSuivies) async {
    try {
      if (etapesSuivies.isEmpty) return null;

      // Trier les étapes par ordre
      etapesSuivies.sort((a, b) => a.ordre.compareTo(b.ordre));

      // Récupérer les détails des étapes depuis la collection 'etapes_suivies'
      List<ParcoursEtape> etapes = [];
      for (var etapeSuivie in etapesSuivies) {
        // On pourrait essayer de récupérer plus de détails depuis Firestore si nécessaire
        final etape = ParcoursEtape(
          id: etapeSuivie.parcoursEtapeId,
          titre: etapeSuivie.commentaire ?? 'Étape ${etapeSuivie.ordre + 1}',
          description: '',
          lieu: '',
          adresse: '',
          latitude: 0,
          longitude: 0,
          prix: 0,
          heure: '',
          imageUrl: etapeSuivie.medias.isNotEmpty &&
                  etapeSuivie.medias.first.type == 'image'
              ? etapeSuivie.medias.first.url
              : '',
          tags: [],
          icon: Icons.place,
        );
        etapes.add(etape);
      }

      return Parcours(
        id: parcoursSuivi.parcoursId,
        titre: 'Parcours du ${_formatDate(parcoursSuivi.dateDebut)}',
        description: parcoursSuivi.commentaire ?? 'Parcours documenté',
        budgetTotal: 0, // Pas d'info sur le budget
        createdAt: parcoursSuivi.dateDebut.toString(),
        etapes: etapes,
        moodTag: null,
        moodColor: null,
      );
    } catch (e) {
      print('Erreur lors de la reconstruction du parcours: $e');
      return null;
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Mes Parcours'),
        backgroundColor: DjayeColors.primary,
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : _historiqueItems.isEmpty
              ? _buildEmptyState()
              : RefreshIndicator(
                  onRefresh: _chargerHistorique,
                  color: DjayeColors.primary,
                  child: ListView.builder(
                    padding: EdgeInsets.all(16),
                    itemCount: _historiqueItems.length,
                    itemBuilder: (context, index) {
                      final item = _historiqueItems[index];
                      return _buildHistoriqueItem(item, index);
                    },
                  ),
                ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.map_outlined,
            size: 80,
            color: Colors.grey[400],
          ),
          SizedBox(height: 16),
          Text(
            'Aucun parcours effectué',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.grey[600],
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Explorez des lieux et créez votre premier parcours !',
            style: TextStyle(
              color: Colors.grey[600],
            ),
          ),
          SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.pop(context);
            },
            icon: Icon(Icons.explore),
            label: Text('Découvrir des parcours'),
            style: ElevatedButton.styleFrom(
              backgroundColor: DjayeColors.primary,
              foregroundColor: Colors.white,
              padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoriqueItem(Map<String, dynamic> item, int index) {
    final parcoursSuivi = item['parcoursSuivi'] as ParcoursSuivi;
    final parcours = item['parcours'] as Parcours;
    final etapesCompletees = item['etapesCompletees'] as int;
    final totalEtapes = item['totalEtapes'] as int;

    final progression =
        totalEtapes > 0 ? (etapesCompletees / totalEtapes) : 0.0;

    String statusText = '';
    Color statusColor = Colors.grey;

    switch (parcoursSuivi.status) {
      case ParcoursSuiviStatus.en_cours:
        statusText = 'En cours';
        statusColor = Colors.blue;
        break;
      case ParcoursSuiviStatus.termine:
        statusText = 'Terminé';
        statusColor = Colors.green;
        break;
      case ParcoursSuiviStatus.abandonne:
        statusText = 'Abandonné';
        statusColor = Colors.red;
        break;
    }

    return Card(
      margin: EdgeInsets.only(bottom: 16),
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        onTap: () {
          _ouvrirDetailsParcours(item);
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: statusColor),
                    ),
                    child: Text(
                      statusText,
                      style: TextStyle(
                        color: statusColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  Spacer(),
                  if (parcours.moodTag != null)
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: parcours.moodColor ?? DjayeColors.primary,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        parcours.moodTag!,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                        ),
                      ),
                    ),
                ],
              ),
              SizedBox(height: 12),
              Text(
                parcours.titre,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 4),
              Text(
                parcours.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.grey[700],
                  fontSize: 14,
                ),
              ),
              SizedBox(height: 16),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '$etapesCompletees/$totalEtapes étapes',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                      Text(
                        '${(progression * 100).toStringAsFixed(0)}%',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      value: progression,
                      backgroundColor: Colors.grey[300],
                      color: statusColor,
                      minHeight: 8,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(Icons.calendar_today,
                          size: 16, color: Colors.grey[600]),
                      SizedBox(width: 4),
                      Text(
                        'Démarré ${timeago.format(parcoursSuivi.dateDebut, locale: 'fr')}',
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  if (parcours.budgetTotal > 0)
                    Row(
                      children: [
                        Icon(Icons.payments_outlined,
                            size: 16, color: Colors.grey[600]),
                        SizedBox(width: 4),
                        Text(
                          '${parcours.budgetTotal.toInt()} FCFA',
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    ).animate().fadeIn(duration: 300.ms).slideY(
          begin: 0.2,
          end: 0,
          delay: (50 * index).ms,
          duration: 400.ms,
          curve: Curves.easeOutQuad,
        );
  }

  void _ouvrirDetailsParcours(Map<String, dynamic> item) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => DetailsHistoriqueParcoursPage(
          parcoursSuivi: item['parcoursSuivi'],
          parcours: item['parcours'],
          etapesSuivies: item['etapesSuivies'],
        ),
      ),
    );
  }
}

class DetailsHistoriqueParcoursPage extends StatelessWidget {
  final ParcoursSuivi parcoursSuivi;
  final Parcours parcours;
  final List<EtapeSuivie> etapesSuivies;

  const DetailsHistoriqueParcoursPage({
    Key? key,
    required this.parcoursSuivi,
    required this.parcours,
    required this.etapesSuivies,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Détails du Parcours'),
        backgroundColor: DjayeColors.primary,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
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
            for (var i = 0; i < etapesSuivies.length; i++)
              _buildEtapeItem(context, etapesSuivies[i], parcours.etapes[i], i),
            if (parcoursSuivi.status == ParcoursSuiviStatus.termine &&
                parcoursSuivi.note != null)
              _buildNoteGlobale(context),
          ],
        ),
      ),
    );
  }

  Widget _buildParcourHeader(BuildContext context) {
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
                if (parcours.moodColor != null)
                  CircleAvatar(
                    backgroundColor: parcours.moodColor!,
                    child: Icon(
                      Icons.map,
                      color: Colors.white,
                    ),
                  ),
                if (parcours.moodColor == null)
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
                        parcours.titre,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (parcours.moodTag != null)
                        Container(
                          margin: EdgeInsets.only(top: 4),
                          padding:
                              EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: parcours.moodColor?.withOpacity(0.1) ??
                                DjayeColors.primary.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            parcours.moodTag!,
                            style: TextStyle(
                              color: parcours.moodColor ?? DjayeColors.primary,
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
              parcours.description,
              style: TextStyle(
                color: Colors.grey[700],
              ),
            ),
            SizedBox(height: 16),
            Divider(),
            SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildInfoItem(
                  icon: Icons.calendar_today,
                  label: 'Démarré le',
                  value: _formatDate(parcoursSuivi.dateDebut),
                ),
                _buildInfoItem(
                  icon: Icons.flag,
                  label: 'Terminé le',
                  value: parcoursSuivi.dateFin != null
                      ? _formatDate(parcoursSuivi.dateFin!)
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
                      '${parcoursSuivi.etapesCompletees.length}/${parcours.etapes.length}',
                ),
                _buildInfoItem(
                  icon: Icons.account_balance_wallet,
                  label: 'Budget',
                  value: '${parcours.budgetTotal.toInt()} FCFA',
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

  Widget _buildEtapeItem(BuildContext context, EtapeSuivie etapeSuivie,
      ParcoursEtape etapeOriginal, int index) {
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
          etapeOriginal.titre,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: etapeSuivie.status == EtapeSuivieStatus.completee
                ? Colors.black87
                : Colors.grey[700],
          ),
        ),
        subtitle: Row(
          children: [
            Icon(etapeOriginal.icon ?? Icons.place,
                size: 12, color: Colors.grey[600]),
            SizedBox(width: 4),
            Expanded(
              child: Text(
                etapeOriginal.lieu,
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
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.location_on, size: 14, color: Colors.grey[700]),
                    SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        etapeOriginal.adresse,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[700],
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 8),
                if (etapeOriginal.description.isNotEmpty) ...[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.description,
                          size: 14, color: Colors.grey[700]),
                      SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          etapeOriginal.description,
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
      ),
    ).animate().fadeIn(duration: 300.ms).slideY(
          begin: 0.2,
          end: 0,
          delay: (100 * index).ms,
          duration: 400.ms,
          curve: Curves.easeOutQuad,
        );
  }

  Widget _buildMediasGrid(BuildContext context, List<Media> medias) {
    final images = medias.where((m) => m.type == 'image').toList();
    final videos = medias.where((m) => m.type == 'video').toList();
    final notes = medias.where((m) => m.type == 'note').toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (images.isNotEmpty) ...[
          Container(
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
          Container(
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
                  i < (parcoursSuivi.note ?? 0).round()
                      ? Icons.star
                      : Icons.star_border,
                  color: DjayeColors.primary,
                  size: 24,
                );
              }),
              SizedBox(width: 8),
              Text(
                '${parcoursSuivi.note}',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: DjayeColors.primary,
                ),
              ),
            ],
          ),
          if (parcoursSuivi.commentaire != null &&
              parcoursSuivi.commentaire!.isNotEmpty) ...[
            SizedBox(height: 12),
            Text(
              'Commentaire:',
              style: TextStyle(
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 4),
            Text(
              parcoursSuivi.commentaire!,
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
