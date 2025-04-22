import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';

class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({super.key});

  @override
  _StatisticsScreenState createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> {
  // Données pour le graphique d'activité récente (7 derniers jours)
  final List<Map<String, dynamic>> weeklyActivityData = [
    {'day': 'Lun', 'visits': 12, 'reservations': 8},
    {'day': 'Mar', 'visits': 16, 'reservations': 10},
    {'day': 'Mer', 'visits': 14, 'reservations': 9},
    {'day': 'Jeu', 'visits': 22, 'reservations': 15},
    {'day': 'Ven', 'visits': 28, 'reservations': 18},
    {'day': 'Sam', 'visits': 35, 'reservations': 24},
    {'day': 'Dim', 'visits': 30, 'reservations': 20},
  ];

  // Données pour le graphique de performance des partenaires
  final List<Map<String, dynamic>> partnerPerformanceData = [
    {'partner': 'Partner A', 'performance': 85, 'color': Colors.blue},
    {'partner': 'Partner B', 'performance': 72, 'color': Colors.green},
    {'partner': 'Partner C', 'performance': 90, 'color': Colors.orange},
    {'partner': 'Partner D', 'performance': 65, 'color': Colors.purple},
    {'partner': 'Partner E', 'performance': 78, 'color': Colors.red},
  ];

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
            icon: Icon(Icons.date_range, color: theme.appBarTheme.foregroundColor),
            onPressed: () => _showDateRangePicker(),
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
              subtitle: "Top 5 des lieux les plus visités",
              child: Column(
                children: List.generate(
                  5,
                  (index) => _buildRankingItem(
                    rank: index + 1,
                    name: "Lieu #${index + 1}",
                    value: "1${5 - index}43 vues",
                  ),
                ),
              ),
            ),
            SizedBox(height: 16),
            _buildStatCard(
              title: "Événements Populaires",
              subtitle: "Top 5 des événements avec le plus de réservations",
              child: Column(
                children: List.generate(
                  5,
                  (index) => _buildRankingItem(
                    rank: index + 1,
                    name: "Événement #${index + 1}",
                    value: "${132 - (index * 17)} réservations",
                  ),
                ),
              ),
            ),
            SizedBox(height: 16),
            _buildStatCard(
              title: "Activité Récente",
              subtitle: "Derniers 7 jours",
              child: Container(
                height: 250,
                padding: EdgeInsets.only(top: 16),
                child: _buildActivityChart(),
              ),
            ),
            SizedBox(height: 16),
            _buildStatCard(
              title: "Partenariats",
              subtitle: "Performance des lieux partenaires",
              child: Container(
                height: 250,
                padding: EdgeInsets.only(top: 16),
                child: _buildPartnerPerformanceChart(),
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
                return Padding(
                  padding: const EdgeInsets.only(top: 8.0),
                  child: Text(
                    weeklyActivityData[value.toInt()]['day'],
                    style: TextStyle(
                      fontSize: 12,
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
                    fontSize: 12,
                    color: isDark ? Colors.white70 : Colors.black54,
                  ),
                );
              },
              reservedSize: 28,
            ),
          ),
          rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: 10,
          getDrawingHorizontalLine: (value) => FlLine(
            color: isDark ? Colors.grey[800] : Colors.grey[200],
            strokeWidth: 1,
          ),
        ),
        borderData: FlBorderData(show: false),
        barGroups: [
          ...weeklyActivityData.asMap().entries.map((entry) {
            final idx = entry.key;
            final data = entry.value;
            return BarChartGroupData(
              x: idx,
              barRods: [
                BarChartRodData(
                  toY: data['visits'].toDouble(),
                  color: theme.colorScheme.primary,
                  width: 12,
                  borderRadius: BorderRadius.circular(4),
                ),
                BarChartRodData(
                  toY: data['reservations'].toDouble(),
                  color: theme.colorScheme.secondary,
                  width: 12,
                  borderRadius: BorderRadius.circular(4),
                ),
              ],
              barsSpace: 4,
            );
          }).toList(),
        ],
      ),
    );
  }

  Widget _buildPartnerPerformanceChart() {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    
    return PieChart(
      PieChartData(
        sectionsSpace: 2,
        centerSpaceRadius: 60,
        sections: partnerPerformanceData.map((partner) {
          return PieChartSectionData(
            color: partner['color'],
            value: partner['performance'].toDouble(),
            title: '${partner['performance']}%',
            radius: 30,
            titleStyle: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          );
        }).toList(),
        pieTouchData: PieTouchData(
          touchCallback: (FlTouchEvent event, pieTouchResponse) {
            // Vous pouvez ajouter une interaction ici si nécessaire
          },
        ),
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

  void _showDateRangePicker() {
    final theme = Theme.of(context);
    
    showDateRangePicker(
      context: context,
      firstDate: DateTime(2023),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: theme.brightness == Brightness.dark 
              ? ThemeData.dark().copyWith(
                  colorScheme: ColorScheme.dark(
                    primary: theme.colorScheme.primary,
                    onPrimary: Colors.white,
                    surface: theme.cardColor,
                    onSurface: theme.textTheme.bodyLarge?.color ?? Colors.white,
                  ),
                )
              : ThemeData.light().copyWith(
                  colorScheme: ColorScheme.light(
                    primary: theme.colorScheme.primary,
                    onPrimary: Colors.white,
                    surface: theme.cardColor,
                    onSurface: theme.textTheme.bodyLarge?.color ?? Colors.black,
                  ),
                ),
          child: child!,
        );
      },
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