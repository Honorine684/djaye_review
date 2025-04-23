import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:djaye_plus/components/notification_badge.dart';
import 'package:djaye_plus/notification/notification_page.dart';
import 'package:djaye_plus/pages/add_event/event_management_screen.dart';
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


class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  @override
  Widget build(BuildContext context) {
    //final themeProvider = Provider.of<ThemeProvider>(context);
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
            icon: Icon(Icons.search, color: isDark ? Colors.white : Colors.black87),
            onPressed: () {},
          ),
          
          NotificationCountBadge(
            child: Container(
              height: 40,
              width: 40,
              decoration: BoxDecoration(
                color: isDark ? Colors.grey[900] : Colors.white,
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
          collection: 'lieux',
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
    
    final categories = ["Restaurants", "Bars", "Plage", "Loisirs", "Hotels", "Autres"];
    final valuesByMonth = [
      [12, 8, 5, 7, 10, 6],  // Janv
      [14, 9, 6, 8, 12, 7],  // Fév
      [15, 11, 7, 9, 13, 8], // Mars
      [18, 12, 9, 11, 15, 10], // Avril
    ];
    
    // Couleurs pour chaque catégorie
    final colors = [
      Color(0xFF2697FF),  // Bleu pour restaurants
      Color(0xFFA4CDFF),  // Bleu clair pour bars
      Color(0xFF26E5FF),  // Cyan pour plages
      Color(0xFF4CAF50),  // Vert pour loisirs
      Color(0xFFFFC107),  // Jaune pour hôtels
      Color(0xFFFF9800),  // Orange pour autres
    ];
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              "Tendances par catégorie",
              style: TextStyle(
                color: isDark ? Colors.white : Colors.black87,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            DropdownButton<String>(
              value: "Avril",
              items: ["Janvier", "Février", "Mars", "Avril"]
                  .map((String month) => DropdownMenuItem<String>(
                        value: month,
                        child: Text(month),
                      ))
                  .toList(),
              onChanged: (String? newValue) {
              },
              dropdownColor: isDark ? Colors.grey[800] : Colors.white,
              style: TextStyle(color: isDark ? Colors.white : Colors.black87),
            ),
          ],
        ),
        SizedBox(height: 10),
        Container(
          height: 300,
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
              Expanded(
                child: BarChart(
                  BarChartData(
                    alignment: BarChartAlignment.spaceAround,
                    maxY: 20,
                    barTouchData: BarTouchData(
                      enabled: true,
                      touchTooltipData: BarTouchTooltipData(
                        getTooltipItem: (group, groupIndex, rod, rodIndex) {
                          return BarTooltipItem(
                            '${categories[group.x.toInt()]}\n${rod.toY.round()} vues',
                            TextStyle(
                              color: isDark ? Colors.white : Colors.black87,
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
                          getTitlesWidget: (value, meta) {
                            if (value >= 0 && value < categories.length) {
                              return Padding(
                                padding: const EdgeInsets.only(top: 8.0),
                                child: Text(
                                  categories[value.toInt()][0], // Première lettre seulement
                                  style: TextStyle(
                                    color: isDark ? Colors.white70 : Colors.black54,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                              );
                            }
                            return const SizedBox();
                          },
                          reservedSize: 30,
                        ),
                      ),
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          getTitlesWidget: (value, meta) {
                            if (value % 5 == 0) {
                              return Text(
                                '${value.toInt()}',
                                style: TextStyle(
                                  color: isDark ? Colors.white70 : Colors.black54,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              );
                            }
                            return const SizedBox();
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
                      horizontalInterval: 5,
                      drawVerticalLine: false,
                      getDrawingHorizontalLine: (value) {
                        return FlLine(
                          color: isDark ? Colors.grey[800]! : Colors.grey[200]!,
                          strokeWidth: 1,
                        );
                      },
                    ),
                    barGroups: List.generate(
                      categories.length,
                      (index) => BarChartGroupData(
                        x: index,
                        barRods: [
                          BarChartRodData(
                            toY: valuesByMonth[3][index].toDouble(), // Avril
                            color: colors[index],
                            width: 18,
                            borderRadius: BorderRadius.vertical(
                              top: Radius.circular(4),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(height: 16),
              Wrap(
                spacing: 16,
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
                      SizedBox(width: 4),
                      Text(
                        categories[index],
                        style: TextStyle(
                          color: isDark ? Colors.white70 : Colors.black87,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: 10),
        StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance.collection('lieux').snapshots(),
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return Center(child: CircularProgressIndicator());
            }
            
            return Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatisticItem(
                  context, 
                  "Total des vues", 
                  "2,580",
                  Icons.visibility, 
                  Color(0xFF2697FF)
                ),
                _buildStatisticItem(
                  context, 
                  "Taux d'engagement", 
                  "12.3%",
                  Icons.favorite, 
                  Color(0xFFFF4081)
                ),
                _buildStatisticItem(
                  context, 
                  "Nouveaux lieux", 
                  "+8 ce mois",
                  Icons.add_location, 
                  Color(0xFF4CAF50)
                ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildStatisticItem(BuildContext context, String title, String value, IconData icon, Color color) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Column(
      children: [
        Container(
          padding: EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: color.withOpacity(0.2),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: color, size: 24),
        ),
        SizedBox(height: 8),
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
            color: isDark ? Colors.white : Colors.black87,
          ),
        ),
        Text(
          title,
          style: TextStyle(
            fontSize: 12,
            color: isDark ? Colors.white70 : Colors.black54,
          ),
        ),
      ],
    );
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
                      
                      // Formater la date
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
  
}