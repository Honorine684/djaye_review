import 'package:djaye/providers/theme_constants.dart';
import 'package:flutter/material.dart';
import 'package:djaye/pages/parcours/parcours_screen.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';
import 'package:flutter_animate/flutter_animate.dart';

class ParcoursSuggestionsWidget extends StatefulWidget {
  const ParcoursSuggestionsWidget({Key? key}) : super(key: key);

  @override
  State<ParcoursSuggestionsWidget> createState() => _ParcoursSuggestionsWidgetState();
}

class _ParcoursSuggestionsWidgetState extends State<ParcoursSuggestionsWidget> {
  String? _currentMood;
  List<Parcours> _parcoursSuggestions = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadParcoursBasedOnMood();
  }

  Future<void> _loadParcoursBasedOnMood() async {
    setState(() => _isLoading = true);
    
    try {
      // Récuppération de l'humeur actuelle de l'utilisateur
      final mood = await MoodService.getCurrentMood();
      
      // Récupération des parcours adaptés à cette humeur
      final parcoursService = ParcoursService();
      List<Parcours> parcours;
      
      if (mood != null) {
        // Essayer de récupérer depuis Firebase
        parcours = await parcoursService.getParcoursRecommandes(mood);
        
        if (parcours.isEmpty) {
          parcours = parcoursService.getParcoursExemples();
        }
      } else {
        parcours = parcoursService.getParcoursExemples();
      }
      
      if (mounted) {
        setState(() {
          _currentMood = mood;
          _parcoursSuggestions = parcours;
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Erreur lors du chargement des parcours: $e');
      if (mounted) {
        setState(() {
          _parcoursSuggestions = ParcoursService().getParcoursExemples();
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return _buildLoadingState();
    }
    
    if (_parcoursSuggestions.isEmpty) {
      return _buildEmptyState();
    }
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
          child: Row(
            children: [
              Container(
                padding: EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: DjayeColors.primary.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.map_outlined,
                  color: DjayeColors.primary,
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _currentMood != null
                          ? 'Parcours pour votre humeur $_currentMood'
                          : 'Parcours suggérés pour vous',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'Des itinéraires personnalisés pour votre journée',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        
        SizedBox(
          height: 280,
          child: ListView.builder(
            padding: EdgeInsets.symmetric(horizontal: 12),
            scrollDirection: Axis.horizontal,
            itemCount: _parcoursSuggestions.length,
            itemBuilder: (context, index) {
              return _buildParcoursCard(
                _parcoursSuggestions[index],
                index,
              );
            },
          ),
        ),
      ],
    );
  }
  
  Widget _buildParcoursCard(Parcours parcours, int index) {
    final color = parcours.moodColor ?? DjayeColors.primary;
    
    return AnimatedCard(
      delay: index * 100,
      child: GestureDetector(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => ParcoursScreen(parcours: parcours),
            ),
          );
        },
        child: Container(
          width: 280,
          margin: EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: color.withOpacity(0.1),
                blurRadius: 10,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // En-tête coloré avec titre et mood
              Container(
                padding: EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      color,
                      color.withOpacity(0.8),
                    ],
                  ),
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(16),
                    topRight: Radius.circular(16),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Text(
                            parcours.titre,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (parcours.moodTag != null)
                          Container(
                            padding: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.3),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              parcours.moodTag!,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                      ],
                    ),
                    SizedBox(height: 8),
                    Text(
                      parcours.description,
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.9),
                        fontSize: 13,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              
              // Infos clés du parcours
              Padding(
                padding: const EdgeInsets.all(12.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildInfoItem(
                      icon: Icons.map,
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
              
              // Liste des étapes (aperçu)
              Expanded(
                child: ListView.builder(
                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 0),
                  itemCount: parcours.etapes.length > 3 ? 3 : parcours.etapes.length,
                  itemBuilder: (context, index) {
                    final etape = parcours.etapes[index];
                    return _buildEtapeListItem(etape, index);
                  },
                ),
              ),
              
              Padding(
                padding: const EdgeInsets.all(12.0),
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => ParcoursScreen(parcours: parcours),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: color,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                    minimumSize: Size(double.infinity, 0),
                  ),
                  child: Text('Voir le parcours'),
                ),
              ),
            ],
          ),
        ),
      ),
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
  
  Widget _buildEtapeListItem(ParcoursEtape etape, int index) {
    return Container(
      margin: EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: DjayeColors.lightBackground,
            ),
            child: Center(
              child: Text(
                "${index + 1}",
                style: TextStyle(
                  color: Colors.black87,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
          ),
          SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  etape.titre,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  "${etape.heure} - ${etape.lieu}",
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 11,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: etape.prix == 0 
                  ? Colors.green.withOpacity(0.1)
                  : DjayeColors.secondary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              etape.prix == 0 
                  ? "Gratuit" 
                  : "${etape.prix.toStringAsFixed(0)} FCFA",
              style: TextStyle(
                color: etape.prix == 0 
                    ? Colors.green
                    : DjayeColors.secondary,
                fontWeight: FontWeight.bold,
                fontSize: 11,
              ),
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildLoadingState() {
    return Container(
      height: 200,
      padding: EdgeInsets.all(16),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 40,
              height: 40,
              child: CircularProgressIndicator(
                color: DjayeColors.primary,
              ),
            ),
            SizedBox(height: 16),
            Text(
              'Chargement des parcours...',
              style: TextStyle(
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildEmptyState() {
    return Container(
      height: 200,
      padding: EdgeInsets.all(24),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.map_outlined,
              size: 48,
              color: Colors.grey[400],
            ),
            SizedBox(height: 16),
            Text(
              'Aucun parcours disponible pour le moment',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[600],
              ),
            ),
            SizedBox(height: 24),
            ElevatedButton(
              onPressed: () {
                _loadParcoursBasedOnMood();
              },
              child: Text('Rafraîchir'),
            ),
          ],
        ),
      ),
    );
  }
}

class AnimatedCard extends StatelessWidget {
  final Widget child;
  final int delay;
  
  const AnimatedCard({
    Key? key,
    required this.child,
    this.delay = 0,
  }) : super(key: key);
  
  @override
  Widget build(BuildContext context) {
    return child
      .animate()
      .fadeIn(delay: Duration(milliseconds: delay), duration: 500.ms)
      .slideX(
        begin: 0.2,
        end: 0,
        delay: Duration(milliseconds: delay),
        duration: 500.ms,
        curve: Curves.easeOutQuad,
      );
  }
}