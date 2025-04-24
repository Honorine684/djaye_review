import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({super.key});

  @override
  _StatisticsScreenState createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  List<DocumentSnapshot> _popularPlaces = [];
  List<DocumentSnapshot> _popularEvents = [];
  List<DocumentSnapshot> _recentActivities = [];
  List<DocumentSnapshot> _partners = [];

  @override
  void initState() {
    super.initState();
    _fetchStatisticsData();
  }

  Future<void> _fetchStatisticsData() async {
    final placesQuery = await _firestore.collection('lieux')
      .orderBy('views', descending: true)
      .limit(5)
      .get();
    
    final eventsQuery = await _firestore.collection('evenements')
      .orderBy('views', descending: true)
      .limit(5)
      .get();
    
    final activitiesQuery = await _firestore.collection('activities')
      .orderBy('timestamp', descending: true)
      .limit(7)
      .get();
    
   final partnersQuery = await _firestore.collection('partenariats')
  .where('status', isEqualTo: 'Actif') 
  .get();

    if (mounted) {
      setState(() {
        _popularPlaces = placesQuery.docs;
        _popularEvents = eventsQuery.docs;
        _recentActivities = activitiesQuery.docs;
        _partners = partnersQuery.docs;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.appBarTheme.backgroundColor,
        title: Text('📊 Statistiques', style: TextStyle(color: theme.appBarTheme.foregroundColor)),
        actions: [
          IconButton(
            icon: Icon(Icons.refresh, color: theme.appBarTheme.foregroundColor),
            onPressed: _fetchStatisticsData,
          ),
          IconButton(
            icon: Icon(Icons.download, color: theme.appBarTheme.foregroundColor),
            onPressed: () => _exportStatistics(),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildStatCard(
              title: "Lieux Populaires",
              subtitle: "Top 5 des lieux les plus vues",
              child: Column(
                children: _popularPlaces.asMap().entries.map((entry) {
                  final index = entry.key;
                  final place = entry.value;
                  return _buildRankingItem(
                    rank: index + 1,
                    name: place['nom'] ?? 'Lieu sans nom',
                    value: "${place['views'] ?? 0} vues",
                  );
                }).toList(),
              ),
            ),
            SizedBox(height: 16),
            _buildStatCard(
              title: "Événements Populaires",
              subtitle: "Top 5 des événements avec le plus de réservations",
              child: Column(
                children: _popularEvents.asMap().entries.map((entry) {
                  final index = entry.key;
                  final event = entry.value;
                  return _buildRankingItem(
                    rank: index + 1,
                    name: event['nom'] ?? 'Événement sans titre',
                    value: "${event['views'] ?? 0} vues",
                  );
                }).toList(),
              ),
            ),
            SizedBox(height: 16),
            _buildStatCard(
              title: "Activité Récente",
              subtitle: "Dernières activités",
              child: Container(
                height: 250,
                padding: EdgeInsets.only(top: 16),
                child: _buildActivityChart(),
              ),
            ),
          
  
          ],
        ),
      ),
    );
  }

  Widget _buildActivityChart() {
  final theme = Theme.of(context);
  final isDark = theme.brightness == Brightness.dark;

  final Map<String, Map<String, int>> dailyActivities = {};
  
  for (final activity in _recentActivities) {
    final date = (activity['timestamp'] as Timestamp).toDate();
    final dayKey = '${date.day}/${date.month}';
    final actionType = activity['actionType'] ?? 'autre';

    dailyActivities.putIfAbsent(dayKey, () => {});
    dailyActivities[dayKey]![actionType] = (dailyActivities[dayKey]![actionType] ?? 0) + 1;
  }

  final days = dailyActivities.keys.toList();
  final actionTypes = _recentActivities
      .map((a) => a['actionType'] as String?)
      .whereType<String>()
      .toSet()
      .toList();

  final actionColors = {
    'create': Colors.green,
    'update': Colors.blue,
    'delete': Colors.red,
    'view': Colors.amber,
    'autre': Colors.grey,
  };

  return BarChart(
    BarChartData(
      alignment: BarChartAlignment.spaceAround,
      barTouchData: BarTouchData(enabled: true),
      titlesData: FlTitlesData(
        show: true,
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            getTitlesWidget: (value, meta) {
              if (value.toInt() >= days.length) return Container();
              return Padding(
                padding: const EdgeInsets.only(top: 8.0),
                child: Text(
                  days[value.toInt()],
                  style: TextStyle(
                    fontSize: 10,
                    color: isDark ? Colors.white70 : Colors.black54,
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
              return Text(
                '${value.toInt()}',
                style: TextStyle(
                  fontSize: 10,
                  color: isDark ? Colors.white70 : Colors.black54,
                ),
              );
            },
            reservedSize: 28,
          ),
        ),
      ),
      gridData: FlGridData(
        show: true,
        drawVerticalLine: false,
        horizontalInterval: 1,
        getDrawingHorizontalLine: (value) => FlLine(
          color: isDark ? Colors.grey[800]! : Colors.grey[200]!,
          strokeWidth: 1,
        ),
      ),
      borderData: FlBorderData(show: false),
      barGroups: days.asMap().entries.map((dayEntry) {
        final dayIndex = dayEntry.key;
        final dayActivities = dailyActivities[dayEntry.value]!;
        
        return BarChartGroupData(
          x: dayIndex,
          barRods: actionTypes.map((actionType) {
            return BarChartRodData(
              toY: (dayActivities[actionType] ?? 0).toDouble(),
              color: actionColors[actionType] ?? Colors.grey,
              width: 12,
              borderRadius: BorderRadius.circular(4),
            );
          }).toList(),
          barsSpace: 4,
        );
      }).toList(),
    ),
  );
}





  Widget _buildStatCard({
    required String title,
    required String subtitle,
    required Widget child,
  }) {
    final theme = Theme.of(context);
    
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: theme.textTheme.titleLarge?.color,
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
          SizedBox(height: 4),
          Text(
            subtitle,
            style: TextStyle(color: theme.textTheme.bodyMedium?.color?.withOpacity(0.7), fontSize: 12),
          ),
          SizedBox(height: 16),
          child,
        ],
      ),
    );
  }

  Widget _buildRankingItem({
    required int rank,
    required String name,
    required String value,
  }) {
    final theme = Theme.of(context);
    
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: rank <= 3 ? Colors.amber.withOpacity(0.2) : Colors.grey.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                "$rank",
                style: TextStyle(
                  color: rank <= 3 ? Colors.amber : Colors.grey,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              name,
              style: TextStyle(color: theme.textTheme.bodyLarge?.color),
            ),
          ),
          Text(
            value,
            style: TextStyle(color: theme.colorScheme.primary),
          ),
        ],
      ),
    );
  }

  void _exportStatistics() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Export des statistiques en cours...'),
        backgroundColor: Theme.of(context).colorScheme.primary,
      ),
    );
  }
}

