import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

class UserStatsChart extends StatefulWidget {
  const UserStatsChart({super.key});

  @override
  State<UserStatsChart> createState() => _UserStatsChartState();
}

class _UserStatsChartState extends State<UserStatsChart> {
  int lieuxCount = 0;
  int eventsCount = 0;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadCounts();
  }

  Future<void> _loadCounts() async {
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;
    if (currentUserId == null) return;

    final lieuxSnapshot = await FirebaseFirestore.instance
        .collection('lieux')
        .where('partenaireId', isEqualTo: currentUserId)
        .get();

    final eventsSnapshot = await FirebaseFirestore.instance
        .collection('evenements')
        .where('partenaireId', isEqualTo: currentUserId)
        .get();

    setState(() {
      lieuxCount = lieuxSnapshot.size;
      eventsCount = eventsSnapshot.size;
      isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final total = lieuxCount + eventsCount;

    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Statistiques',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 250,
          child: BarChart(
            BarChartData(
              alignment: BarChartAlignment.spaceAround,
              maxY: ([
                    lieuxCount.toDouble(),
                    eventsCount.toDouble(),
                    total.toDouble()
                  ].reduce((a, b) => a > b ? a : b)) +
                  2,
              barGroups: [
                BarChartGroupData(x: 0, barRods: [
                  BarChartRodData(
                    toY: lieuxCount.toDouble(),
                    color: Colors.blueAccent,
                    width: 22,
                    borderRadius: BorderRadius.circular(6),
                  )
                ]),
                BarChartGroupData(x: 1, barRods: [
                  BarChartRodData(
                    toY: eventsCount.toDouble(),
                    color: Colors.green,
                    width: 22,
                    borderRadius: BorderRadius.circular(6),
                  )
                ]),
                BarChartGroupData(x: 2, barRods: [
                  BarChartRodData(
                    toY: total.toDouble(),
                    color: Colors.deepPurple,
                    width: 22,
                    borderRadius: BorderRadius.circular(6),
                  )
                ]),
              ],
              titlesData: FlTitlesData(
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    getTitlesWidget: (value, _) {
                      switch (value.toInt()) {
                        case 0:
                          return const Text('Lieux');
                        case 1:
                          return const Text('Événements');
                        case 2:
                          return const Text('Total');
                        default:
                          return const Text('');
                      }
                    },
                    reservedSize: 32,
                  ),
                ),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 30,
                    getTitlesWidget: (value, _) =>
                        Text(value.toInt().toString()),
                  ),
                ),
                topTitles:
                    AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles:
                    AxisTitles(sideTitles: SideTitles(showTitles: false)),
              ),
              gridData: FlGridData(show: true),
              borderData: FlBorderData(show: false),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text('Total: $total éléments',
            style: TextStyle(fontWeight: FontWeight.w500, color: Colors.grey[700])),
      ],
    );
  }
}
