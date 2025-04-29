import 'package:djaye/pages/parcours/parcours_screen.dart';
import 'package:djaye/providers/theme_constants.dart';
import 'package:djaye/services/parcours/saved_parcours_service.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'dart:ui';

class SavedParcoursScreen extends StatefulWidget {
  const SavedParcoursScreen({Key? key}) : super(key: key);

  @override
  _SavedParcoursScreenState createState() => _SavedParcoursScreenState();
}

class _SavedParcoursScreenState extends State<SavedParcoursScreen> {
  final SavedParcoursService _savedParcoursService = SavedParcoursService();
  List<Parcours> _parcours = [];
  bool _isLoading = true;
  bool _isDeleting = false;
  String? _deletingId;

  @override
  void initState() {
    super.initState();
    _loadParcours();
  }

  Future<void> _loadParcours() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final parcours = await _savedParcoursService.getUserParcours();
      if (mounted) {
        setState(() {
          _parcours = parcours;
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Erreur lors du chargement des parcours: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur lors du chargement des parcours')),
        );
      }
    }
  }

  Future<void> _deleteParcours(String parcoursId) async {
    setState(() {
      _isDeleting = true;
      _deletingId = parcoursId;
    });

    try {
      final success = await _savedParcoursService.deleteParcours(parcoursId);
      if (success) {
        setState(() {
          _parcours.removeWhere((parcours) => parcours.id == parcoursId);
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Parcours supprimé avec succès')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur lors de la suppression du parcours')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur: $e')),
      );
    } finally {
      setState(() {
        _isDeleting = false;
        _deletingId = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text('Mes Parcours'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        /* flexibleSpace: ClipRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    DjayeColors.primary.withOpacity(0.7),
                    DjayeColors.secondary.withOpacity(0.7),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
            ),
          ),
        ), */
        actions: [
          IconButton(
            icon: Icon(Icons.refresh),
            onPressed: _loadParcours,
          ),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              DjayeColors.primary.withOpacity(0.05),
              Theme.of(context).scaffoldBackgroundColor,
            ],
          ),
        ),
        child: _isLoading
            ? Center(child: CircularProgressIndicator())
            : _parcours.isEmpty
                ? _buildEmptyState()
                : _buildParcoursList(),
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
            color: Colors.grey.withOpacity(0.5),
          ),
          SizedBox(height: 16),
          Text(
            'Aucun parcours sauvegardé',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.grey[700],
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Vos parcours sauvegardés apparaîtront ici',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[600],
            ),
          ),
          SizedBox(height: 24),
          ElevatedButton.icon(
            icon: Icon(Icons.add),
            label: Text('Créer un parcours'),
            onPressed: () {
              Navigator.pop(context); 
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: DjayeColors.primary,
              foregroundColor: Colors.white,
              padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(30),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildParcoursList() {
    return ListView.builder(
      padding: EdgeInsets.only(top: 100, left: 16, right: 16, bottom: 16),
      itemCount: _parcours.length,
      itemBuilder: (context, index) {
        final parcours = _parcours[index];
        return _buildParcoursCard(parcours, index);
      },
    );
  }

  Widget _buildParcoursCard(Parcours parcours, int index) {
    final bool isDeleting = _isDeleting && _deletingId == parcours.id;

    return Card(
      margin: EdgeInsets.only(bottom: 16),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => ParcoursScreen(parcours: parcours),
            ),
          ).then((_) => _loadParcours()); 
        },
        child: Stack(
          children: [
            
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                
                ClipRRect(
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
                    child: Container(
                      padding: EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            (parcours.moodColor ?? DjayeColors.primary).withOpacity(0.8),
                            (parcours.moodColor ?? DjayeColors.secondary).withOpacity(0.6),
                          ],
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  parcours.titre,
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                SizedBox(height: 8),
                                Text(
                                  parcours.description,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Colors.white.withOpacity(0.9),
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          if (parcours.moodTag != null)
                            Container(
                              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: Colors.white.withOpacity(0.3), width: 1),
                              ),
                              child: Text(
                                parcours.moodTag!,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.white,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                
                
                Padding(
                  padding: EdgeInsets.all(16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildInfoItem(
                        icon: Icons.place,
                        value: "${parcours.etapes.length}",
                        label: "Étapes",
                      ),
                      _buildInfoItem(
                        icon: Icons.access_time,
                        value: parcours.dureeEstimee,
                        label: "Durée",
                      ),
                      _buildInfoItem(
                        icon: Icons.account_balance_wallet,
                        value: "${parcours.budgetTotal.toStringAsFixed(0)}",
                        label: "FCFA",
                      ),
                    ],
                  ),
                ),
                
                
                if (parcours.etapes.isNotEmpty)
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.grey.withOpacity(0.05),
                      borderRadius: BorderRadius.only(
                        bottomLeft: Radius.circular(16),
                        bottomRight: Radius.circular(16),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Itinéraire',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: DjayeColors.primary,
                          ),
                        ),
                        SizedBox(height: 8),
                        ...parcours.etapes.take(2).map((etape) => 
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8.0),
                            child: Row(
                              children: [
                                Container(
                                  width: 24,
                                  height: 24,
                                  decoration: BoxDecoration(
                                    color: (parcours.moodColor ?? DjayeColors.primary).withOpacity(0.2),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Center(
                                    child: Text(
                                      '${parcours.etapes.indexOf(etape) + 1}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: parcours.moodColor ?? DjayeColors.primary,
                                      ),
                                    ),
                                  ),
                                ),
                                SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    etape.titre,
                                    style: TextStyle(fontSize: 13),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                Text(
                                  '${etape.prix.toStringAsFixed(0)} FCFA',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.grey[700],
                                  ),
                                ),
                              ],
                            ),
                          )
                        ).toList(),
                        
                        
                        if (parcours.etapes.length > 2)
                          Padding(
                            padding: const EdgeInsets.only(left: 32.0, top: 4.0),
                            child: Text(
                              'Et ${parcours.etapes.length - 2} autre(s) étape(s)...',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey[600],
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                
                
                Padding(
                  padding: EdgeInsets.all(16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      OutlinedButton.icon(
                        icon: isDeleting
                            ? SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.red,
                                ),
                              )
                            : Icon(Icons.delete, size: 16),
                        label: Text('Supprimer'),
                        onPressed: isDeleting
                            ? null
                            : () => _confirmDeleteParcours(parcours.id),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.red,
                          side: BorderSide(color: Colors.red),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(30),
                          ),
                        ),
                      ),
                      SizedBox(width: 8),
                      ElevatedButton.icon(
                        icon: Icon(Icons.visibility, size: 16),
                        label: Text('Voir'),
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => ParcoursScreen(parcours: parcours),
                            ),
                          ).then((_) => _loadParcours());
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: DjayeColors.primary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(30),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            
            
            Positioned(
              top: 0,
              right: 0,
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.5),
                  borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(12),
                  ),
                ),
                child: Text(
                  '${parcours.etapes.length} étapes',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ).animate().fadeIn(
      delay: Duration(milliseconds: index * 100),
      duration: Duration(milliseconds: 300),
    ).slideX(
      begin: 0.2,
      end: 0,
      delay: Duration(milliseconds: index * 100),
      duration: Duration(milliseconds: 400),
      curve: Curves.easeOutQuad,
    );
  }

  Widget _buildInfoItem({
    required IconData icon,
    required String value,
    required String label,
  }) {
    return Column(
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 16,
              color: DjayeColors.primary,
            ),
            SizedBox(width: 4),
            Text(
              value,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ],
        ),
        SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            color: Colors.grey[600],
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Future<void> _confirmDeleteParcours(String parcoursId) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('Confirmer la suppression'),
          content: Text('Voulez-vous vraiment supprimer ce parcours ?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text('Annuler'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(
                'Supprimer',
                style: TextStyle(color: Colors.red),
              ),
            ),
          ],
        );
      },
    );

    if (result == true) {
      await _deleteParcours(parcoursId);
    }
  }
}