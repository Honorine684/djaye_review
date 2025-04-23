import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:djaye_pro/add_event/add_event.dart';
import 'package:djaye_pro/add_lieu/add_lieu.dart';
import 'package:djaye_pro/components/notification_badge.dart';
import 'package:djaye_pro/pages/commandes_historique_page.dart';
import 'package:djaye_pro/pages/ma_fiche_page.dart';
import 'package:djaye_pro/notifications/notification_page.dart';
import 'package:djaye_pro/pages/statistiques_page.dart';
import 'package:djaye_pro/promotions/build_promotion.dart';
import 'package:djaye_pro/promotions/see_promotion.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:icons_plus/icons_plus.dart';
import 'package:intl/intl.dart';
import 'package:flutter_speed_dial/flutter_speed_dial.dart'; 
import 'package:djaye_shared_services/djaye_shared_services.dart';
import 'package:fl_chart/fl_chart.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> with SingleTickerProviderStateMixin {
  
  late TabController _tabController;
  final List<String> _tabTitles = ['Dashboard', 'Statistiques', 'Revenus'];
  
  // Données statiques pour le graphique des vues par jour
  final List<Map<String, dynamic>> _viewsData = [
    {'day': 'Lun', 'views': 23},
    {'day': 'Mar', 'views': 27},
    {'day': 'Mer', 'views': 21},
    {'day': 'Jeu', 'views': 32},
    {'day': 'Ven', 'views': 37},
    {'day': 'Sam', 'views': 29},
    {'day': 'Dim', 'views': 18},
  ];
  
  String nom = '';
  String prenom = '';
  String email = '';
  String photoUrl = '';
  String phone = ''; 
  String website = ''; 
  String location = '';

  Future<void> _loadUserData() async {
    await getUserData();
    if (mounted) setState(() {});
  }

  Future<void> getUserData() async {
    try {
      final User? currentUser = Auth().currentUser;
      DocumentSnapshot userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(currentUser!.uid)
          .get();

      if (userDoc.exists) {
        setState(() {
          nom = userDoc.get('nom') ?? '';
          prenom = userDoc.get('prenom') ?? '';
          email = currentUser.email ?? '';
          photoUrl = userDoc.get('photo') ?? '';
          phone = userDoc.get('phone') ?? 'Non renseigné';
          website = userDoc.get('website') ?? 'Non renseigné';
          location = userDoc.get('location') ?? 'Non renseigné';
        });
      }
    } catch (e) {
      print("Erreur lors de la récupération de l'user: $e");
    }
  }
  
  Future<Map<String, List<Map<String, dynamic>>>> _chargerLieuxEtEvenements() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return {'lieux': [], 'events': []};

    final lieuxSnapshots = await FirebaseFirestore.instance
        .collection('lieux')
        .where('partenaireId', isEqualTo: user.uid)
        .get();

    final eventsSnapshots = await FirebaseFirestore.instance
        .collection('evenements')
        .where('partenaireId', isEqualTo: user.uid)
        .get();

    final lieux = lieuxSnapshots.docs.map((doc) => {
      'id': doc.id,
      'nom': doc['nom'] ?? 'Lieu sans nom',
    }).toList();

    final events = eventsSnapshots.docs.map((doc) => {
      'id': doc.id,
      'nom': doc['nom'] ?? 'Événement sans nom',
    }).toList();

    return {
      'lieux': lieux,
      'events': events,
    };
  }
  
  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabTitles.length, vsync: this);
    _loadUserData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hour = DateTime.now().hour;
    String greeting;
    
    if (hour < 12) {
      greeting = 'Bonjour';
    } else if (hour < 18) {
      greeting = 'Bon après-midi';
    } else {
      greeting = 'Bonsoir';
    }

    final screenSize = MediaQuery.of(context).size;
    final isSmallScreen = screenSize.width < 600;
    final isMediumScreen = screenSize.width >= 600 && screenSize.width < 900;
    
    return DefaultTabController(
      length: _tabTitles.length,
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: const Text('Djaye_Pro'),
          actions: [
            NotificationCountBadge(
              child: Container(
                height: 40,
                width: 40,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      spreadRadius: 0.5,
                      blurRadius: 2,
                      offset: const Offset(1, 1),
                    ),
                  ],
                ),
                child: IconButton(
                  color: isDark ? Colors.white : Colors.black87,
                  icon: const Icon(Iconsax.notification_bing_outline),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                         builder: (context) => NotificationsPage(),
                      ),
                     );
                  },
                ),
              ),
            ),
          ],
          bottom: TabBar(
            controller: _tabController,
            tabs: _tabTitles.map((title) => Tab(text: title)).toList(),
            indicatorColor: Theme.of(context).primaryColor,
            labelColor: Theme.of(context).primaryColor,
            unselectedLabelColor: Colors.grey,
          ),
        ),
        body: TabBarView(
          controller: _tabController,
          children: [
            _buildDashboardTab(isSmallScreen, isMediumScreen, greeting),
            StatistiquesPage(),
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.monetization_on,
                    size: 100,
                    color: Colors.grey[400],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Aperçu des revenus',
                    style: TextStyle(
                      fontSize: 20,
                      color: Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 8),
                  ElevatedButton(
                    onPressed: () {},
                    child: const Text('Voir le détail'),
                  ),
                ],
              ),
            ),
          ],
        ),
        floatingActionButton: SpeedDial(
          animatedIcon: AnimatedIcons.menu_close,
          animatedIconTheme: const IconThemeData(size: 22.0),
          backgroundColor: Theme.of(context).primaryColor,
          foregroundColor: Colors.white,
          visible: true,
          curve: Curves.bounceIn,
          overlayColor: Colors.black,
          overlayOpacity: 0.5,
          tooltip: 'Actions rapides',
          elevation: 8.0,
          shape: const CircleBorder(),
          children: [
            SpeedDialChild(
              child: const Icon(Icons.add_location),
              backgroundColor: Colors.blue,
              foregroundColor: Colors.white,
              label: 'Ajouter un lieu',
              labelStyle: const TextStyle(fontSize: 16.0),
              onTap:(){
                Navigator.push(context, MaterialPageRoute(builder: (context)=> const Addlieu()));
              }
            ),
            SpeedDialChild(
              child: const Icon(Icons.event),
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
              label: 'Ajouter un événement',
              labelStyle: const TextStyle(fontSize: 16.0),
              onTap: (){
                Navigator.push(context, MaterialPageRoute(builder: (context)=> const AddEvent()));
              },
            ),
            SpeedDialChild(
              child: const Icon(Icons.local_offer),
              backgroundColor: Colors.purple,
              foregroundColor: Colors.white,
              label: 'Nouvelle promotion',
              labelStyle: const TextStyle(fontSize: 16.0),
              onTap: () async {
                final selection = await showDialog<Map<String, dynamic>>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('Choisir une cible'),
                    content: FutureBuilder<Map<String, List<Map<String, dynamic>>>>(
                      future: _chargerLieuxEtEvenements(),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState == ConnectionState.waiting) {
                          return const Center(child: CircularProgressIndicator());
                        }
                        
                        if (!snapshot.hasData || 
                            (snapshot.data!['lieux']!.isEmpty && snapshot.data!['events']!.isEmpty)) {
                          return const Text('Aucun lieu ou événement disponible');
                        }

                        return SingleChildScrollView(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (snapshot.data!['lieux']!.isNotEmpty) ...[
                                const Text('Lieux', style: TextStyle(fontWeight: FontWeight.bold)),
                                const SizedBox(height: 8),
                                ...snapshot.data!['lieux']!.map((lieu) => 
                                  ListTile(
                                    title: Text(lieu['nom']),
                                    onTap: () => Navigator.of(context).pop({
                                      'id': lieu['id'],
                                      'type': 'lieu'
                                    }),
                                  )
                                ),
                              ],
                              if (snapshot.data!['events']!.isNotEmpty) ...[
                                const SizedBox(height: 16),
                                const Text('Événements', style: TextStyle(fontWeight: FontWeight.bold)),
                                const SizedBox(height: 8),
                                ...snapshot.data!['events']!.map((event) => 
                                  ListTile(
                                    title: Text(event['nom']),
                                    onTap: () => Navigator.of(context).pop({
                                      'id': event['id'],
                                      'type': 'event'
                                    }),
                                  )
                                ),
                              ],
                            ],
                          ),
                        );
                      },
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text('Annuler'),
                      ),
                    ],
                  ),
                );
                if (selection != null) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => PromotionManager(
                        idItem: selection['id'],
                        typeItem: selection['type'],
                      ),
                    ),
                  );
                }
              }
            )
          ],
        ),
      ),
    );
  }

  Widget _buildDashboardTab(bool isSmallScreen, bool isMediumScreen, String greeting) {
    return RefreshIndicator(
      onRefresh: () async {
        await Future.delayed(const Duration(seconds: 1));
        // Vous pouvez ajouter ici la logique pour rafraîchir les données
      },
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: EdgeInsets.all(isSmallScreen ? 12.0 : 16.0),
              physics: const AlwaysScrollableScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildWelcomeSection(isSmallScreen, greeting),
                  SizedBox(height: isSmallScreen ? 16 : 24),
                  Row(
                    children: [
                      Expanded(
                        child: _buildStatCard(
                          'Vues totales',
                          '18',
                          Icons.visibility,
                          Colors.blue,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _buildStatCard(
                          'Commandes',
                          '18',
                          Icons.shopping_cart,
                          Colors.orange,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _buildStatCard(
                          'Clics',
                          '5',
                          Icons.touch_app,
                          Colors.green,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _buildStatCard(
                          'Note moyenne',
                          '8',
                          Icons.star,
                          Colors.amber,
                        ),
                      ),
                    ],
                  ),

                  SizedBox(height: isSmallScreen ? 16 : 24),
                  
                  // Graphique des vues (remplace le widget de commande en cours)
                  _buildViewsStatsSection(isSmallScreen),

                  SizedBox(height: isSmallScreen ? 24 : 32),
                  _buildPromotionSection(isSmallScreen),
                  const SizedBox(height: 24),
                  _buildEventsSection(isSmallScreen),
                  const SizedBox(height: 100), 
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildViewsStatsSection(bool isSmallScreen) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                const Icon(Icons.trending_up, size: 20),
                const SizedBox(width: 8),
                const Text(
                  'Statistiques des vues',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            TextButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const StatistiquesPage()),
                );
              },
              icon: const Icon(Icons.chevron_right),
              label: const Text('Détails'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          height: 220,
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.grey.withOpacity(0.1),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Vues quotidiennes',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: Colors.grey[700],
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Derniers 7 jours',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey,
                ),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: _buildViewsChart(),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildViewsChart() {
    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        maxY: 40,
        barTouchData: BarTouchData(
          enabled: true,
          touchTooltipData: BarTouchTooltipData(
            getTooltipItem: (group, groupIndex, rod, rodIndex) {
              return BarTooltipItem(
                '${_viewsData[groupIndex]['views']} vues',
                const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              );
            },
          ),
        ),
        titlesData: FlTitlesData(
          show: true,
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (double value, TitleMeta meta) {
                final index = value.toInt();
                if (index < 0 || index >= _viewsData.length) {
                  return const SizedBox.shrink();
                }
                return Text(
                  _viewsData[index]['day'],
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                );
              },
              reservedSize: 30,
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (double value, TitleMeta meta) {
                return Text(
                  value.toInt().toString(),
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w400,
                  ),
                );
              },
              reservedSize: 30,
            ),
          ),
          topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        borderData: FlBorderData(show: false),
        gridData: FlGridData(
          show: true,
          horizontalInterval: 10,
          drawVerticalLine: false,
          getDrawingHorizontalLine: (value) {
            return FlLine(
              color: Colors.grey.shade200,
              strokeWidth: 1,
            );
          },
        ),
        barGroups: _viewsData.asMap().entries.map((entry) {
          final index = entry.key;
          final data = entry.value;
          return BarChartGroupData(
            x: index,
            barRods: [
              BarChartRodData(
                toY: data['views'].toDouble(),
                color: Theme.of(context).primaryColor,
                width: 20,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(4),
                  topRight: Radius.circular(4),
                ),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }

  Widget _buildWelcomeSection(bool isSmallScreen, String greeting) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(isSmallScreen ? 12 : 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Theme.of(context).primaryColor.withOpacity(0.7),
            Theme.of(context).primaryColor.withOpacity(0.3),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.2),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: isSmallScreen
          ? Column(
              children: [
                Row(
                  children: [
                    _buildAvatar(),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildGreeting(greeting),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const MaFichePage()),
                      );
                    },
                    icon: const Icon(Icons.edit),
                    label: const Text('Modifier fiche'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Theme.of(context).primaryColor,
                    ),
                  ),
                ),
              ],
            )
          : Row(
              children: [
                _buildAvatar(),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildGreeting(greeting),
                ),
                ElevatedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const MaFichePage()),
                    );
                  },
                  icon: const Icon(Icons.edit),
                  label: const Text('Modifier fiche'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: Theme.of(context).primaryColor,
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildAvatar() {
    String userName = "$nom $prenom".trim(); 
    String initials = "";

    if (userName.isNotEmpty) {
      initials = userName.split(' ').where((word) => word.isNotEmpty).map((word) {
        return word.isNotEmpty ? word[0].toUpperCase() : '';
      }).join();
    }

    if (initials.isEmpty) {
      initials = "U";
    }

    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: Theme.of(context).colorScheme.surface,
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: CircleAvatar(
        radius: 30,
        backgroundColor: Colors.white.withOpacity(0.9),
        child: Text(
          initials,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Theme.of(context).primaryColor,
          ),
        ),
      ),
    );
  }

  Widget _buildGreeting(String greeting) {
    String userName = "$nom $prenom";
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$greeting, $userName',
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Voici un résumé de votre activité',
          style: TextStyle(
            color: Colors.white.withOpacity(0.9),
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 8),
            Text(
              title,
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 24,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPromotionSection(bool isSmallScreen) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Promotions actives',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            GestureDetector(
              onTap: () {
                // Navigation vers la page complète des promotions
              },
              child: const Text('voir tout', style: TextStyle(fontSize: 15)),
            )
          ],
        ),
        const SizedBox(height: 12),
        PromotionDisplay(
          isDashboard: true,
          showTitle: false,
          cardHeight: 260,
          maxItems: 5,
          onEditPromotion: (promoId) {
            // Fonction pour éditer une promotion
          },
        ),
      ],
    );
  }

  Widget _buildEventsSection(bool isSmallScreen) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Événements récents',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            TextButton(
              onPressed: () {},
              child: const Text('Voir tout'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 150,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              _buildEventCard(
                title: 'Soirée dégustation',
                date: '25/05',
                location: 'Restaurant Le Délice',
              ),
              const SizedBox(width: 12),
              _buildEventCard(
                title: 'Atelier cuisine',
                date: '30/05',
                location: 'Espace Culinaire',
              ),
              const SizedBox(width: 12),
              _buildEventCard(
                title: 'Fête des mères',
                date: '02/06',
                location: 'Salle des fêtes',
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildEventCard({required String title, required String date, required String location}) {
    return Container(
      width: 200,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Icon(
                  Icons.event,
                  size: 16,
                  color: Colors.red[400],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                date,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            location,
            style: TextStyle(
              color: Colors.grey[600],
              fontSize: 12,
            ),
          ),
          const Spacer(),
          ElevatedButton(
            onPressed: () {},
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(double.infinity, 36),
            ),
            child: const Text('Détails'),
          ),
        ],
      ),
    );
  }
}