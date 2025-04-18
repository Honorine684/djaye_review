import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';

class ActivityChartWidget extends StatefulWidget {
  const ActivityChartWidget({Key? key}) : super(key: key);

  @override
  State<ActivityChartWidget> createState() => _ActivityChartWidgetState();
}

class _ActivityChartWidgetState extends State<ActivityChartWidget> {
  final List<DailyActivity> activityData = [
    DailyActivity(day: 'Lun', primaryValue: 12, secondaryValue: 7),
    DailyActivity(day: 'Mar', primaryValue: 16, secondaryValue: 10),
    DailyActivity(day: 'Mer', primaryValue: 14, secondaryValue: 8),
    DailyActivity(day: 'Jeu', primaryValue: 22, secondaryValue: 15),
    DailyActivity(day: 'Ven', primaryValue: 28, secondaryValue: 18),
    DailyActivity(day: 'Sam', primaryValue: 35, secondaryValue: 24),
    DailyActivity(day: 'Dim', primaryValue: 30, secondaryValue: 20),
  ];

  final Color _primaryColor = Color(0xFFE91E63); // Rose
  final Color _secondaryColor = Color(0xFF3F51B5); // Bleu

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            spreadRadius: 1,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Activité Récente',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          Text(
            'Derniers 7 jours',
            style: TextStyle(
              fontSize: 14,
              color: Colors.black54,
            ),
          ),
          SizedBox(height: 20),
          Container(
            height: 250,
            child: _buildBarChart(),
          ),
        ],
      ),
    );
  }

  Widget _buildBarChart() {
    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        maxY: 40, // Valeur max sur l'axe Y
        barTouchData: BarTouchData(
          enabled: true,
          touchTooltipData: BarTouchTooltipData(
          
            tooltipPadding: EdgeInsets.all(8),
            tooltipMargin: 8,
            tooltipRoundedRadius: 8,
            getTooltipItem: (group, groupIndex, rod, rodIndex) {
              String day = activityData[groupIndex].day;
              String value = rod.toY.toInt().toString();
              String label = rodIndex == 0 ? 'Visites' : 'Actions';
              return BarTooltipItem(
                '$day: $value $label',
                TextStyle(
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
              getTitlesWidget: (value, meta) {
                if (value < 0 || value >= activityData.length) {
                  return const SizedBox();
                }
                return Padding(
                  padding: const EdgeInsets.only(top: 8.0),
                  child: Text(
                    activityData[value.toInt()].day,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.black54,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                );
              },
              reservedSize: 28,
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                if (value % 5 != 0) return const SizedBox();
                return Padding(
                  padding: const EdgeInsets.only(right: 8.0),
                  child: Text(
                    value.toInt().toString(),
                    style: TextStyle(
                      fontSize: 10,
                      color: Colors.black54,
                    ),
                  ),
                );
              },
              reservedSize: 28,
            ),
          ),
          topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        borderData: FlBorderData(
          show: false,
        ),
        gridData: FlGridData(
          show: true,
          horizontalInterval: 5,
          drawVerticalLine: false,
          getDrawingHorizontalLine: (value) {
            return FlLine(
              color: Colors.black12,
              strokeWidth: 1,
              dashArray: [5, 5],
            );
          },
        ),
        barGroups: _getBarGroups(),
      ),
    );
  }

  List<BarChartGroupData> _getBarGroups() {
    return List.generate(activityData.length, (index) {
      final data = activityData[index];
      final double width = 12;
      final double spacing = 4;
      
      return BarChartGroupData(
        x: index,
        groupVertically: false,
        barRods: [
          // Première barre (valeur primaire - rose)
          BarChartRodData(
            toY: data.primaryValue.toDouble(),
            color: _primaryColor,
            width: width,
            borderRadius: BorderRadius.vertical(top: Radius.circular(4)),
          ),
          // Deuxième barre (valeur secondaire - bleue)
          BarChartRodData(
            toY: data.secondaryValue.toDouble(),
            color: _secondaryColor,
            width: width,
            borderRadius: BorderRadius.vertical(top: Radius.circular(4)),
          ),
        ],
        barsSpace: spacing,
      );
    });
  }
}

class DailyActivity {
  final String day;
  final int primaryValue;   // Valeur pour la barre rose
  final int secondaryValue; // Valeur pour la barre bleue

  DailyActivity({
    required this.day,
    required this.primaryValue,
    required this.secondaryValue,
  });
}

// Widget d'exemple pour utiliser le graphique
class ActivityDashboard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Tableau de Bord'),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ActivityChartWidget(),
            // Autres widgets du tableau de bord...
          ],
        ),
      ),
    );
  }
}