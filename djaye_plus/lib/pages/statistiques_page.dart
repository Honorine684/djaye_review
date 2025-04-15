import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';

class StatistiquesPage extends StatefulWidget {
  const StatistiquesPage({super.key});

  @override
  State<StatistiquesPage> createState() => _StatistiquesPageState();
}
class _StatistiquesPageState extends State<StatistiquesPage> {
  final List<Map<String, dynamic>> _dataVues = [
    {'jour': 'Lun', 'value': 230},
    {'jour': 'Mar', 'value': 180},
    {'jour': 'Mer', 'value': 270},
    {'jour': 'Jeu', 'value': 250},
    {'jour': 'Ven', 'value': 320},
    {'jour': 'Sam', 'value': 350},
    {'jour': 'Dim', 'value': 310},
  ];

  final List<Map<String, dynamic>> _dataCommandes = [
    {'jour': 'Lun', 'value': 10},
    {'jour': 'Mar', 'value': 8},
    {'jour': 'Mer', 'value': 12},
    {'jour': 'Jeu', 'value': 14},
    {'jour': 'Ven', 'value': 18},
    {'jour': 'Sam', 'value': 22},
    {'jour': 'Dim', 'value': 16},
  ];

  final List<Map<String, dynamic>> _dataClics = [
    {'jour': 'Lun', 'value': 45},
    {'jour': 'Mar', 'value': 38},
    {'jour': 'Mer', 'value': 52},
    {'jour': 'Jeu', 'value': 48},
    {'jour': 'Ven', 'value': 64},
    {'jour': 'Sam', 'value': 72},
    {'jour': 'Dim', 'value': 58},
  ];

  final List<Map<String, int>> _dataNotes = [
    {'note': 1, 'count': 5},
    {'note': 2, 'count': 8},
    {'note': 3, 'count': 15},
    {'note': 4, 'count': 42},
    {'note': 5, 'count': 30},
  ];

  double get _moyenneNotes {
    double somme = 0;
    int total = 0;
    
    for (var data in _dataNotes) {
      somme += data['note']! * data['count']!; // Ajout de ! pour indiquer que c'est non-null
      total += data['count']!;
    }
    
    return somme / total;
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Statistiques'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Cartes synthétiques
            Row(
              children: [
                Expanded(
                  child: _buildStatCard(
                    'Vues totales',
                    _dataVues.map((data) => data['value'] as int).reduce((a, b) => a + b).toString(),
                    Icons.visibility,
                    Colors.blue,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildStatCard(
                    'Commandes',
                    _dataCommandes.map((data) => data['value'] as int).reduce((a, b) => a + b).toString(),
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
                    _dataClics.map((data) => data['value'] as int).reduce((a, b) => a + b).toString(),
                    Icons.touch_app,
                    Colors.green,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildStatCard(
                    'Note moyenne',
                    _moyenneNotes.toStringAsFixed(1),
                    Icons.star,
                    Colors.amber,
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: 32),
            
            // Graphique des vues
            _buildSectionTitle('Vues par jour', Colors.blue),
            const SizedBox(height: 8),
            SizedBox(
              height: 200,
              child: _buildLineChart(_dataVues, Colors.blue),
            ),
            
            const SizedBox(height: 32),
            
            // Graphique des commandes
            _buildSectionTitle('Commandes par jour', Colors.orange),
            const SizedBox(height: 8),
            SizedBox(
              height: 200,
              child: _buildBarChart(_dataCommandes, Colors.orange),
            ),
            
            const SizedBox(height: 32),
            
            // Graphique des clics
            _buildSectionTitle('Clics par jour', Colors.green),
            const SizedBox(height: 8),
            SizedBox(
              height: 200,
              child: _buildLineChart(_dataClics, Colors.green),
            ),
            
            const SizedBox(height: 32),
            
            // Histogramme des notes
            _buildSectionTitle('Répartition des notes', Colors.amber),
            const SizedBox(height: 8),
            SizedBox(
              height: 200,
              child: _buildNotesHistogram(),
            ),
            
            const SizedBox(height: 24),
          ],
        ),
      ),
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

  Widget _buildSectionTitle(String title, Color color) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 24,
          color: color,
        ),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildLineChart(List<Map<String, dynamic>> data, Color color) {
    return LineChart(
      LineChartData(
        gridData: FlGridData(
          show: true,
          drawVerticalLine: true,
          horizontalInterval: 50,
          verticalInterval: 1,
          getDrawingHorizontalLine: (value) {
            return FlLine(
              color: Colors.grey[300],
              strokeWidth: 1,
            );
          },
          getDrawingVerticalLine: (value) {
            return FlLine(
              color: Colors.grey[300],
              strokeWidth: 1,
            );
          },
        ),
        titlesData: FlTitlesData(
          show: true,
          rightTitles: AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          topTitles: AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 30,
              interval: 1,
              getTitlesWidget: (value, meta) {
                if (value >= 0 && value < data.length) {
                  return Text(
                    data[value.toInt()]['jour'],
                    style: const TextStyle(
                      color: Colors.black,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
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
              interval: 50,
              getTitlesWidget: (value, meta) {
                return Text(
                  value.toInt().toString(),
                  style: const TextStyle(
                    color: Colors.black,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                );
              },
              reservedSize: 40,
            ),
          ),
        ),
        borderData: FlBorderData(
          show: true,
          border: Border.all(color: Colors.grey[300]!),
        ),
        minX: 0,
        maxX: data.length - 1,
        minY: 0,
        maxY: (data.map((item) => item['value'] as int).reduce((a, b) => a > b ? a : b) / 50).ceil() * 50,
        lineBarsData: [
          LineChartBarData(
            spots: data.asMap().entries.map((entry) {
              return FlSpot(entry.key.toDouble(), entry.value['value'].toDouble());
            }).toList(),
            isCurved: true,
            color: color,
            barWidth: 3,
            isStrokeCapRound: true,
            dotData: FlDotData(show: true),
            belowBarData: BarAreaData(
              show: true,
              color: color.withOpacity(0.2),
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
      maxY: (data.map((item) => item['value'] as int).reduce((a, b) => a > b ? a : b) / 5).ceil() * 5,
      barTouchData: BarTouchData(
        enabled: true,
        touchTooltipData: BarTouchTooltipData(
          tooltipRoundedRadius: 4,
          tooltipMargin: 0,
          getTooltipItem: (group, groupIndex, rod, rodIndex) {
            return BarTooltipItem(
              '${data[groupIndex]['jour']}: ${rod.toY.toInt()}\n',
              const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                
              )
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
                if (value >= 0 && value < data.length) {
                  return Text(
                    data[value.toInt()]['jour'],
                    style: const TextStyle(
                      color: Colors.black,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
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
              reservedSize: 30,
              interval: 5,
              getTitlesWidget: (value, meta) {
                return Text(
                  value.toInt().toString(),
                  style: const TextStyle(
                    color: Colors.black,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                );
              },
            ),
          ),
          topTitles: AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
        ),
        gridData: FlGridData(
          show: true,
          horizontalInterval: 5,
          getDrawingHorizontalLine: (value) {
            return FlLine(
              color: Colors.grey[300],
              strokeWidth: 1,
            );
          },
        ),
        borderData: FlBorderData(
          show: true,
          border: Border.all(color: Colors.grey[300]!),
        ),
        barGroups: data.asMap().entries.map((entry) {
          return BarChartGroupData(
            x: entry.key,
            barRods: [
              BarChartRodData(
                toY: entry.value['value'].toDouble(),
                color: color,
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

 Widget _buildNotesHistogram() {
    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        maxY: ((_dataNotes.map((item) => item['count'] as int).reduce((a, b) => a > b ? a : b) / 10).ceil() * 10).toDouble(),
        barTouchData: BarTouchData(
          enabled: true,
          touchTooltipData: BarTouchTooltipData(
            getTooltipItem: (group, groupIndex, rod, rodIndex) {
              final note = groupIndex + 1;
              final count = _dataNotes[groupIndex]['count'];
              return BarTooltipItem(
                '$note étoile${note > 1 ? 's' : ''}: $count avis',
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
                  return SizedBox(
                    width: 30,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '${_dataNotes[index]['note']}',
                          style: const TextStyle(
                            color: Colors.black,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                        const Icon(Icons.star, size: 14, color: Colors.amber),
                      ],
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
              reservedSize: 30,
              interval: 10,
              getTitlesWidget: (value, meta) {
                return Text(
                  value.toInt().toString(),
                  style: const TextStyle(
                    color: Colors.black,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                );
              },
            ),
          ),
          topTitles: AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
        ),
        gridData: FlGridData(
          show: true,
          horizontalInterval: 10,
          getDrawingHorizontalLine: (value) {
            return FlLine(
              color: Colors.grey[300],
              strokeWidth: 1,
            );
          },
        ),
        borderData: FlBorderData(
          show: true,
          border: Border.all(color: Colors.grey[300]!),
        ),
        barGroups: _dataNotes.asMap().entries.map((entry) {
          // Couleur qui varie en fonction de la note (rouge à vert)
          final color = Color.lerp(Colors.red, Colors.green, entry.value['note']! / 5)!;
          
          return BarChartGroupData(
            x: entry.key,
            barRods: [
              BarChartRodData(
                toY: entry.value['count']!.toDouble(), // Correction ici: utilisation de 'count' au lieu de 'value'
                color: color,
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
}