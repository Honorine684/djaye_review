import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:cloud_firestore/cloud_firestore.dart'; // ou votre package de base de données

class StatistiquesPage extends StatefulWidget {
  const StatistiquesPage({super.key});

  @override
  State<StatistiquesPage> createState() => _StatistiquesPageState();
}

class _StatistiquesPageState extends State<StatistiquesPage> {
  List<Map<String, dynamic>> _dataVues = [];
  List<Map<String, dynamic>> _dataCommandes = [];
  List<Map<String, dynamic>> _dataClics = [];
  List<Map<String, int>> _dataNotes = [];
  bool _isLoading = true;
  String? _userId;

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  Future<void> _fetchData() async {
    try {
      _userId = FirebaseAuth.instance.currentUser?.uid;
      
      await _fetchViewsData();
      await _fetchOrdersData();
      await _fetchClicksData();
      await _fetchRatingsData();

      setState(() {
        _isLoading = false;
      });
    } catch (e) {
      print('Erreur lors de la récupération des données: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _fetchViewsData() async {
    final lieuxQuery = await FirebaseFirestore.instance
        .collection('lieux')
        .where('partnerIdId', isEqualTo: _userId)
        .get();
    
    final eventsQuery = await FirebaseFirestore.instance
        .collection('evenements')
        .where('partenaireId', isEqualTo: _userId)
        .get();

    int totalViews = 0;
for (var doc in lieuxQuery.docs) {
  totalViews += (doc['views'] as int?) ?? 0;
}
for (var doc in eventsQuery.docs) {
  totalViews += (doc['views'] as int?) ?? 0;
}

    _dataVues = [
      {'jour': 'Lun', 'value': (totalViews * 0.15).round()},
      {'jour': 'Mar', 'value': (totalViews * 0.12).round()},
      {'jour': 'Mer', 'value': (totalViews * 0.18).round()},
      {'jour': 'Jeu', 'value': (totalViews * 0.14).round()},
      {'jour': 'Ven', 'value': (totalViews * 0.20).round()},
      {'jour': 'Sam', 'value': (totalViews * 0.12).round()},
      {'jour': 'Dim', 'value': (totalViews * 0.09).round()},
    ];
  }

  Future<void> _fetchOrdersData() async {
    _dataCommandes = [
      {'jour': 'Lun', 'value': 10},
      {'jour': 'Mar', 'value': 8},
      {'jour': 'Mer', 'value': 12},
      {'jour': 'Jeu', 'value': 14},
      {'jour': 'Ven', 'value': 18},
      {'jour': 'Sam', 'value': 22},
      {'jour': 'Dim', 'value': 16},
    ];
  }

  Future<void> _fetchClicksData() async {
    _dataClics = [
      {'jour': 'Lun', 'value': 45},
      {'jour': 'Mar', 'value': 38},
      {'jour': 'Mer', 'value': 52},
      {'jour': 'Jeu', 'value': 48},
      {'jour': 'Ven', 'value': 64},
      {'jour': 'Sam', 'value': 72},
      {'jour': 'Dim', 'value': 58},
    ];
  }

  Future<void> _fetchRatingsData() async {
    _dataNotes = [
      {'note': 1, 'count': 5},
      {'note': 2, 'count': 8},
      {'note': 3, 'count': 15},
      {'note': 4, 'count': 42},
      {'note': 5, 'count': 30},
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Statistiques'),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.transparent,
        foregroundColor: Theme.of(context).primaryColor,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSectionTitle('Vues sur vos lieux et événements', Colors.blue),
                  const SizedBox(height: 16),
                  _buildChartContainer(
                    child: SizedBox(
                      height: 250,
                      child: _buildLineChart(_dataVues, Colors.blue),
                    ),
                  ),
                  
                  const SizedBox(height: 24),
                  
                  _buildSectionTitle('Achat par jour', Colors.orange),
                  const SizedBox(height: 16),
                  _buildChartContainer(
                    child: SizedBox(
                      height: 250,
                      child: _buildBarChart(_dataCommandes, Colors.orange),
                    ),
                  ),
                  
                  const SizedBox(height: 24),
                  
                  _buildSectionTitle('Clics sur vos liens', Colors.green),
                  const SizedBox(height: 16),
                  _buildChartContainer(
                    child: SizedBox(
                      height: 250,
                      child: _buildLineChart(_dataClics, Colors.green),
                    ),
                  ),
                  
                  const SizedBox(height: 24),
                  
                  _buildSectionTitle('Avis des utilisateurs', Colors.amber),
                  const SizedBox(height: 16),
                  _buildChartContainer(
                    child: SizedBox(
                      height: 250,
                      child: _buildNotesHistogram(),
                    ),
                  ),
                  
                  const SizedBox(height: 24),
                ],
              ),
            ),
    );
  }

  Widget _buildSectionTitle(String title, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          height: 1,
          color: Colors.grey[300],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Container(
              width: 4,
              height: 24,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(2),
            )),
            const SizedBox(width: 12),
            Text(
              title,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).primaryColor,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildChartContainer({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 2,
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _buildLineChart(List<Map<String, dynamic>> data, Color color) {
    return LineChart(
      LineChartData(
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: _calculateInterval(data),
          getDrawingHorizontalLine: (value) {
            return FlLine(
              color: Colors.grey[200],
              strokeWidth: 1,
            );
          },
        ),
        titlesData: FlTitlesData(
          show: true,
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 30,
              getTitlesWidget: (value, meta) {
                final index = value.toInt();
                if (index >= 0 && index < data.length) {
                  return Padding(
                    padding: const EdgeInsets.only(top: 8.0),
                    child: Text(
                      data[index]['jour'],
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 12,
                      ),
                    ),
                  );
                }
                return const Text('');
              },
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: _calculateInterval(data),
              getTitlesWidget: (value, meta) {
                return Text(
                  value.toInt().toString(),
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 12,
                  ),
                );
              },
              reservedSize: 40,
            ),
          ),
        ),
        borderData: FlBorderData(
          show: false,
        ),
        minX: 0,
        maxX: data.length - 1,
        minY: 0,
        maxY: data.map((e) => e['value'] as int).reduce((a, b) => a > b ? a : b).toDouble() * 1.1,
        lineBarsData: [
          LineChartBarData(
            spots: data.asMap().entries.map((entry) {
              return FlSpot(entry.key.toDouble(), entry.value['value'].toDouble());
            }).toList(),
            isCurved: true,
            color: color,
            barWidth: 3,
            isStrokeCapRound: true,
            dotData: const FlDotData(show: true),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                colors: [color.withOpacity(0.3), color.withOpacity(0.1)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBarChart(List<Map<String, dynamic>> data, Color color) {
    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        maxY: data.map((e) => e['value'] as int).reduce((a, b) => a > b ? a : b).toDouble() * 1.1,
        barTouchData: BarTouchData(
          enabled: true,
          touchTooltipData: BarTouchTooltipData(
            getTooltipItem: (group, groupIndex, rod, rodIndex) {
              return BarTooltipItem(
                '${data[groupIndex]['jour']}\n${rod.toY.toInt()}',
                const TextStyle(color: Colors.white),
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
                final index = value.toInt();
                if (index >= 0 && index < data.length) {
                  return Padding(
                    padding: const EdgeInsets.only(top: 8.0),
                    child: Text(
                      data[index]['jour'],
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 12,
                      ),
                    ),
                  );
                }
                return const Text('');
              },
              reservedSize: 30,
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: _calculateInterval(data),
              getTitlesWidget: (value, meta) {
                return Text(
                  value.toInt().toString(),
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 12,
                  ),
                );
              },
              reservedSize: 40,
            ),
          ),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: _calculateInterval(data),
          getDrawingHorizontalLine: (value) {
            return FlLine(
              color: Colors.grey[200],
              strokeWidth: 1,
            );
          },
        ),
        borderData: FlBorderData(show: false),
        barGroups: data.asMap().entries.map((entry) {
          return BarChartGroupData(
            x: entry.key,
            barRods: [
              BarChartRodData(
                toY: entry.value['value'].toDouble(),
                color: color,
                width: 20,
                borderRadius: BorderRadius.circular(4),
                backDrawRodData: BackgroundBarChartRodData(
                  show: true,
                  toY: data.map((e) => e['value'] as int).reduce((a, b) => a > b ? a : b).toDouble() * 1.1,
                  color: Colors.grey[100],
                ),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }

  Widget _buildNotesHistogram() {
    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        maxY: _dataNotes.map((e) => e['count']!).reduce((a, b) => a > b ? a : b).toDouble() * 1.1,
        barTouchData: BarTouchData(
          enabled: true,
          touchTooltipData: BarTouchTooltipData(
            getTooltipItem: (group, groupIndex, rod, rodIndex) {
              final note = groupIndex + 1;
              return BarTooltipItem(
                '$note ⭐\n${rod.toY.toInt()} avis',
                const TextStyle(color: Colors.white),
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
                final index = value.toInt();
                if (index >= 0 && index < _dataNotes.length) {
                  return Padding(
                    padding: const EdgeInsets.only(top: 8.0),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: List.generate(
                        _dataNotes[index]['note']!,
                        (i) => const Icon(Icons.star, size: 12, color: Colors.amber),
                      ),
                    ),
                  );
                }
                return const Text('');
              },
              reservedSize: 30,
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: _calculateInterval(_dataNotes),
              getTitlesWidget: (value, meta) {
                return Text(
                  value.toInt().toString(),
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 12,
                  ),
                );
              },
              reservedSize: 40,
            ),
          ),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: _calculateInterval(_dataNotes),
          getDrawingHorizontalLine: (value) {
            return FlLine(
              color: Colors.grey[200],
              strokeWidth: 1,
            );
          },
        ),
        borderData: FlBorderData(show: false),
        barGroups: _dataNotes.asMap().entries.map((entry) {
          final color = Color.lerp(
            Colors.red.shade300,
            Colors.green.shade300,
            entry.value['note']! / 5,
          )!;
          
          return BarChartGroupData(
            x: entry.key,
            barRods: [
              BarChartRodData(
                toY: entry.value['count']!.toDouble(),
                color: color,
                width: 30,
                borderRadius: BorderRadius.circular(4),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }

  double _calculateInterval(List<dynamic> data) {
    final maxValue = data.map((e) => e['value'] ?? e['count']).reduce((a, b) => a > b ? a : b);
    if (maxValue <= 10) return 2;
    if (maxValue <= 20) return 5;
    if (maxValue <= 50) return 10;
    if (maxValue <= 100) return 20;
    return 50;
  }
}