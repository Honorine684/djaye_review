import 'package:djaye/providers/theme_provider.dart';
import 'package:flutter/material.dart';
import 'package:djaye/providers/theme_constants.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';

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
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDarkMode = themeProvider.isDarkMode;
    return Scaffold(
      appBar: AppBar(
        title: Text('Détails du Parcours'),
        backgroundColor: isDarkMode ? DjayeColors.darkSurface : DjayeColors.lightSurface,
        foregroundColor: isDarkMode ? DjayeColors.lightText : DjayeColors.darkText,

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
              _buildEtapeItem(context, etapesSuivies[i], i),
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

  Widget _buildEtapeItem(BuildContext context, EtapeSuivie etapeSuivie, int index) {
  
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
              
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.location_on, size: 14, color: Colors.grey[700]),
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
                    Icon(Icons.description, size: 14, color: Colors.grey[700]),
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