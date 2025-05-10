import 'package:djaye/pages/parcours/documentation/detail_historique_parcours.dart';
import 'package:djaye/providers/theme_provider.dart';
import 'package:flutter/material.dart';
import 'package:djaye/providers/theme_constants.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';
import 'package:provider/provider.dart';
import 'package:timeago/timeago.dart' as timeago;
import 'package:flutter_animate/flutter_animate.dart';

class HistoriqueParcoursPage extends StatefulWidget {
  const HistoriqueParcoursPage({super.key});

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
        
        
        try {
          
          final etapesSuivies =
              await _parcoursSuiviService.getEtapesSuivies(parcoursSuivi.id);

          
          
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

      
      etapesSuivies.sort((a, b) => a.ordre.compareTo(b.ordre));

      
      List<ParcoursEtape> etapes = [];
      for (var etapeSuivie in etapesSuivies) {
        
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
        budgetTotal: 0, 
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
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDarkMode = themeProvider.isDarkMode;
    return Scaffold(
      appBar: AppBar(
        title: Text('Mes Parcours'),
        backgroundColor: isDarkMode ? DjayeColors.darkSurface : DjayeColors.lightSurface,
        foregroundColor: isDarkMode ? DjayeColors.lightText : DjayeColors.darkText,
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : _historiqueItems.isEmpty
              ? _buildEmptyState()
              : RefreshIndicator(
                  onRefresh: _chargerHistorique,
                  color: DjayeColors.primary,
                  child: ListView.builder(
                    padding: EdgeInsets.fromLTRB(16, 16, 16, 100),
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


