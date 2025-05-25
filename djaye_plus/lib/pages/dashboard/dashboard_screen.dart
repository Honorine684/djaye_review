import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:djaye_plus/components/notification_badge.dart';
import 'package:djaye_plus/notification/notification_page.dart';
import 'package:djaye_plus/notification/redaction_notification_partenaire.dart';
import 'package:djaye_plus/pages/add_event/event_management_screen.dart';
import 'package:djaye_plus/pages/dashboard/commision.dart';
import 'package:djaye_plus/pages/dashboard/recent_activity_screen.dart';
import 'package:djaye_plus/partner/partner_list_screen.dart';
import 'package:flutter/material.dart';
import 'package:djaye_plus/constants.dart';
import 'package:icons_plus/icons_plus.dart';
import 'package:fl_chart/fl_chart.dart';
import '../add_lieu/location_management_screen.dart';
import 'function_card.dart';
import 'statistics_screen.dart';
import 'activity_item.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';
import 'package:intl/intl.dart';


class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  int totalViews = 0;
  int newPlacesThisMonth = 0;
  int totalClients = 0;
  bool isLoading = true;

    @override
  void initState() {
    super.initState();
    _loadStatistics();
  }
  Future<void> _loadStatistics() async {
    try {
      final placesSnapshot = await FirebaseFirestore.instance
          .collection('lieux')
          .get();
      
      int viewsSum = 0;
      placesSnapshot.docs.forEach((doc) {
        viewsSum += (doc.data()['views'] ?? 0) as int;
      });

      final now = DateTime.now();
      final firstDayOfMonth = DateTime(now.year, now.month, 1);
      
      final newPlacesSnapshot = await FirebaseFirestore.instance
          .collection('lieux')
          .where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(firstDayOfMonth))
          .get();

      final clientsSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .where('role', isEqualTo: 'client')
          .get();

      setState(() {
        totalViews = viewsSum;
        newPlacesThisMonth = newPlacesSnapshot.docs.length;
        totalClients = clientsSnapshot.docs.length;
        isLoading = false;
      });
    } catch (e) {
      print('Erreur lors du chargement des statistiques: $e');
      setState(() => isLoading = false);
    }
  }

  String _formatNumber(int number) {
    return NumberFormat.decimalPattern('fr').format(number);
  }
   Future<Map<String, int>> _fetchCategoryData() async {
  final FirebaseFirestore firestore = FirebaseFirestore.instance;

  final categoriesSnapshot = await firestore
      .collection('categories')
      .where('type', isEqualTo: 'place')
      .get();

  final List<String> categories = categoriesSnapshot.docs
      .map((doc) => doc['nom'] as String)
      .toList();

  Map<String, int> categoryCounts = {};

  for (String category in categories) {
    final lieuxSnapshot = await firestore
        .collection('lieux')
        .where('categorieNom', isEqualTo: category)
        .get();

    categoryCounts[category] = lieuxSnapshot.docs.length;
  }

  return categoryCounts;
}

  @override
Widget build(BuildContext context) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  final colorScheme = Theme.of(context).colorScheme;
  
  return Scaffold(
    backgroundColor: colorScheme.surface,
    appBar: AppBar(
      backgroundColor: colorScheme.surface,
      elevation: 0,
      title: Text(
        'Admin Dashboard',
        style: TextStyle(color: isDark ? Colors.white : Colors.black87),
      ),
      actions: [
        IconButton(
          icon: Icon(Icons.money, color: isDark ? Colors.white : Colors.black87),
          onPressed: () {
            Navigator.push(context, MaterialPageRoute(builder: (context)=>const CommissionSettingsPage()));
          },
        ),
        
        CustomNotificationBadge(
          badgeColor: Theme.of(context).colorScheme.secondary,
          size: 16,
          child: IconButton(
            icon: Icon(Iconsax.notification_bing_outline),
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
      ],
    ),
    body: SingleChildScrollView(
      padding: EdgeInsets.all(defaultPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(height: 16),
          _buildHeader(context),
          SizedBox(height: 20),
          _buildFunctionGrid(context),
          SizedBox(height: 24),
          _buildStatisticsChart(context),
          SizedBox(height: 24),
          _buildRecentActivities(context),
          SizedBox(height: 20),
        ],
      ),
    ),
    floatingActionButton: FloatingActionButton(
      backgroundColor: Theme.of(context).colorScheme.primary,
      foregroundColor: Colors.white,
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      onPressed: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => AdminNotificationScreen(),
          ),
        );
      },
      child: const Icon(Icons.notifications_active_outlined, size: 28),
    ),
    floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
  );
}

  Widget _buildHeader(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Row(
      children: [
        Text(
          "Gestion",
          style: TextStyle(
            color: isDark ? Colors.white : Colors.black87,
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildFunctionGrid(BuildContext context) {
    return GridView.count(
      shrinkWrap: true,
      physics: NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      crossAxisSpacing: 16,
      mainAxisSpacing: 16,
      childAspectRatio: 1.3,
      children: [
        _buildCountCard(
          collection: 'lieux',
          color: const Color(0xFF2697FF),
          title: "📍 Lieux",
          description: "Restaurants, bars, autres lieux",
          route: LocationManagementScreen(),
        ),
        
        _buildCountCard(
          collection: 'evenements', 
          color: const Color(0xFFA4CDFF),
          title: "📅 Événements",
          description: "Concerts, expos, spectacles",
          route: EventManagementScreen(),
        ),
        
        _buildCountCard(
          collection: 'partenariats',
          color: const Color(0xFF26E5FF),
          title: "⭐ Partenariats",
          description: "Lieux partenaires",
          route: PartnerListScreen(), 
         // filter: (query) => query.where('etat', isEqualTo: 'partenaire'),
        ),
        
        FunctionCard(
          color: Colors.green,
          title: "📊 Statistiques",
          description: "Analyses et tendances",
          count: "Voir détails",
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => StatisticsScreen()),
          ),
        ),
      ],
    );
  }

Widget _buildStatisticsChart(BuildContext context) {
  final isDark = Theme.of(context).brightness == Brightness.dark;

  return FutureBuilder(
    future: _fetchCategoryData(),
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) {
        return Center(child: CircularProgressIndicator());
      }

      if (!snapshot.hasData || snapshot.data == null) {
        return Text("Aucune donnée disponible");
      }

      final data = snapshot.data as Map<String, int>;
      final categories = data.keys.toList();
      final counts = data.values.toList();

      final colors = [
        Color(0xFF2697FF),
        Color(0xFFA4CDFF),
        Color(0xFF26E5FF),
        Color(0xFF4CAF50),
        Color(0xFFFFC107),
        Color(0xFFFF9800),
        ...List.generate(categories.length - 6, (index) => Colors.primaries[index % Colors.primaries.length]),
      ];

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Tendances par catégorie",
            style: TextStyle(
              color: isDark ? Colors.white : Colors.black87,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 10),
          Container(
            height: 300,
            padding: EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark ? Colors.grey[900] : Colors.white,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              children: [
                Expanded(
                  child: BarChart(
                    BarChartData(
                      maxY: (counts.reduce((a, b) => a > b ? a : b) + 5).toDouble(),
                      barGroups: List.generate(
                        categories.length,
                        (index) => BarChartGroupData(
                          x: index,
                          barRods: [
                            BarChartRodData(
                              toY: counts[index].toDouble(),
                              color: colors[index],
                              width: 18,
                              borderRadius: BorderRadius.vertical(top: Radius.circular(4)),
                            ),
                          ],
                        ),
                      ),
                      titlesData: FlTitlesData(
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            getTitlesWidget: (value, meta) {
                              return Padding(
                                padding: const EdgeInsets.only(top: 8.0),
                                child: Text(
                                  categories[value.toInt()][0],
                                  style: TextStyle(
                                    color: isDark ? Colors.white70 : Colors.black54,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            getTitlesWidget: (value, meta) {
                              if (value % 5 == 0) {
                                return Text('${value.toInt()}',
                                  style: TextStyle(
                                    color: isDark ? Colors.white70 : Colors.black54,
                                    fontWeight: FontWeight.bold,
                                  ),
                                );
                              }
                              return const SizedBox();
                            },
                          ),
                        ),
                        topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      ),
                      borderData: FlBorderData(show: false),
                      gridData: FlGridData(show: true, horizontalInterval: 5),
                    ),
                  ),
                ),
                SizedBox(height: 16),
Wrap(
  spacing: 12,
  runSpacing: 8,
  alignment: WrapAlignment.center,
  children: List.generate(
    categories.length,
    (index) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: colors[index],
            shape: BoxShape.circle,
          ),
        ),
        SizedBox(width: 6),
        Text(
          "${categories[index][0]} = ${categories[index]}",
          style: TextStyle(
            fontSize: 12,
            color: isDark ? Colors.white70 : Colors.black87,
          ),
        ),
      ],
    ),
  ),
),

              ],
            ),
          ),

          Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        _buildStatisticItem(
          context, 
          "Total des vues", 
          isLoading ? '...' : _formatNumber(totalViews),
          Icons.visibility, 
          const Color(0xFF2697FF)
        ),
        _buildStatisticItem(
          context, 
          "Clients actifs", 
          isLoading ? '...' : _formatNumber(totalClients),
          Icons.people, 
          const Color(0xFFFF4081)
        ),
        _buildStatisticItem(
          context, 
          "Nouveaux lieux", 
          isLoading ? '...' : '+$newPlacesThisMonth ce mois',
          Icons.add_location, 
          const Color(0xFF4CAF50)
        ),
      ],
    )]);
          },
        );
      
    
  }

    Widget _buildStatisticItem(BuildContext context, String title, String value, IconData icon, Color color) {
    return Container(
      width:MediaQuery.of(context).size.width*0.3,
      height:MediaQuery.of(context).size.height*0.18,
      child:Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color,size: 15,),
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: color,
                fontSize: 12
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Colors.grey,
              ),
            ),
          ],
        ),
      ),
    ) ,
    );
  }
}

  Widget _buildCountCard({
    required String collection,
    required Color color,
    required String title,
    required String description,
    required Widget route,
    Query Function(Query query)? filter,
  }) {
    return StreamBuilder<QuerySnapshot>(
      stream: () {
        Query query = FirebaseFirestore.instance.collection(collection);
        if (filter != null) {
          query = filter(query);
        }
        return query.snapshots();
      }(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return FunctionCard(
            color: color,
            title: title,
            description: "Erreur de chargement",
            count: "? éléments",
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => route),
            ),
          );
        }

        if (!snapshot.hasData) {
          return FunctionCard(
            color: color,
            title: title,
            description: "Chargement...",
            count: "... éléments",
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => route),
            ),
          );
        }

        final count = snapshot.data!.size;
        final suffix = collection == 'lieux' ? 'lieux' : 
                      collection == 'evenements' ? 'événements' : 'éléments';

        return FunctionCard(
          color: color,
          title: title,
          description: description,
          count: "$count $suffix",
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => route),
          ),
        );
      },
    );
  }

  Widget _buildRecentActivities(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              "Dernières Activités",
              style: TextStyle(
                color: isDark ? Colors.white : Colors.black87,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            GestureDetector(
              onTap: (){
                Navigator.push(context, MaterialPageRoute(builder: (context)=> ActivitiesPage()));
              },
              child: Text(
              "Voir plus",
              style: TextStyle(
                color: isDark ? Colors.white : const Color(0xFFFF6B81),
                fontSize: 16,
              ),
            ),
            )
          
          ],
        ),
        Container(
          padding: EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isDark ? Colors.grey[900] : Colors.white,
            borderRadius: BorderRadius.circular(10),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 5,
                spreadRadius: 1,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            children: [
              _buildActivityHeader(context),
              SizedBox(height: 10),
              StreamBuilder<List<UserActivity>>(
                stream: ActivityService().getRecentActivities(limit: 5),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return Center(
                      child: CircularProgressIndicator(),
                    );
                  }
                  
                  if (snapshot.hasError) {
                    return Center(
                      child: Text(
                        "Erreur lors du chargement des activités",
                        style: TextStyle(color: Colors.red),
                      ),
                    );
                  }
                  
                  final activities = snapshot.data ?? [];
                  
                  if (activities.isEmpty) {
                    return Center(
                      child: Text(
                        "Aucune activité récente",
                        style: TextStyle(
                          color: isDark ? Colors.white70 : Colors.black54,
                        ),
                      ),
                    );
                  }
                  
                  return Column(
                    children: activities.map((activity) {
                      IconData icon;
                      Color color;
                      
                      if (activity.elementType == 'lieu') {
                        icon = Icons.place;
                        color = Colors.blue;
                      } else if (activity.elementType == 'evenement') {
                        icon = Icons.event;
                        color = Colors.orange;
                      } else {
                        icon = Icons.star;
                        color = Colors.amber;
                      }
                      
                      // Définir l'action
                      String actionText;
                      
                      switch (activity.actionType) {
                        case 'create':
                          actionText = 'Créé';
                          break;
                        case 'update':
                          actionText = 'Modifié';
                          break;
                        case 'delete':
                          actionText = 'Supprimé';
                          color = Colors.red;
                          break;
                        case 'partner':
                          actionText = 'Partenariat';
                          icon = Icons.handshake;
                          color = Colors.green;
                          break;
                        default:
                          actionText = 'Action';
                      }
                      
                      DateTime date = activity.timestamp.toDate();
                      String formattedDate = "${date.day.toString().padLeft(2, '0')}-${date.month.toString().padLeft(2, '0')}-${date.year.toString().substring(2)}";
                      
                      return ActivityItem(
                        icon: icon,
                        color: color,
                        name: activity.elementName,
                        date: formattedDate,
                        action: actionText,
                      );
                    }).toList(),
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildActivityHeader(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Row(
      children: [
        Expanded(
          flex: 2,
          child: Text(
            "Élément",
            style: TextStyle(color: isDark ? Colors.grey : Colors.grey[700]),
          ),
        ),
        Expanded(
          child: Text(
            "Date",
            style: TextStyle(color: isDark ? Colors.grey : Colors.grey[700]),
          ),
        ),
        Expanded(
          child: Text(
            "Action",
            style: TextStyle(color: isDark ? Colors.grey : Colors.grey[700]),
          ),
        ),
      ],
    );
  }
  
