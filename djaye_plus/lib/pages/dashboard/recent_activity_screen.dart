import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';
import 'package:intl/intl.dart';

class ActivitiesPage extends StatefulWidget {
  const ActivitiesPage({super.key});

  @override
  State<ActivitiesPage> createState() => _ActivitiesPageState();
}

class _ActivitiesPageState extends State<ActivitiesPage> {
  final ActivityService _activityService = ActivityService();
  final ScrollController _scrollController = ScrollController();
  bool _isLoading = false;
  final int _perPage = 15;
  DocumentSnapshot? _lastDocument;
  bool _hasMore = true;
  DateTimeRange? _selectedWeek;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_loadMore);
    _selectedWeek = _getCurrentWeek();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  DateTimeRange _getCurrentWeek() {
    final now = DateTime.now();
    final start = now.subtract(Duration(days: now.weekday - 1));
    final end = start.add(const Duration(days: 6));
    return DateTimeRange(start: start, end: end);
  }

  Future<void> _loadMore() async {
    if (!_isLoading && _hasMore && _scrollController.position.pixels == _scrollController.position.maxScrollExtent) {
      setState(() => _isLoading = true);
      
      try {
        final newActivities = await _activityService.getActivitiesPaginated(
          lastDocument: _lastDocument,
          limit: _perPage,
          dateRange: _selectedWeek,
        );

        if (newActivities.isNotEmpty) {
          _lastDocument = newActivities.last;
        }

        setState(() {
          _hasMore = newActivities.isNotEmpty && newActivities.length >= _perPage;
          _isLoading = false;
        });
      } catch (e) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur lors du chargement: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Historique des Activités'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_alt),
            onPressed: () => _showFilterDialog(context),
          ),
        ],
      ),
      body: StreamBuilder<List<UserActivity>>(
        stream: _activityService.getAllActivities(dateRange: _selectedWeek),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text('Erreur: ${snapshot.error}'));
          }

          final activities = snapshot.data ?? [];

          if (activities.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.history, size: 50, color: Colors.grey),
                  const SizedBox(height: 16),
                  Text(
                    _selectedWeek == null 
                      ? 'Aucune activité récente'
                      : 'Aucune activité cette semaine',
                    style: const TextStyle(fontSize: 18),
                  ),
                  if (_selectedWeek != null) ...[
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: () => setState(() => _selectedWeek = null),
                      child: const Text('Voir toutes les activités'),
                    ),
                  ],
                ],
              ),
            );
          }

          final activitiesByWeek = _groupActivitiesByWeek(activities);

          return RefreshIndicator(
            onRefresh: () async {
              setState(() {
                _lastDocument = null;
                _hasMore = true;
              });
            },
            child: ListView.builder(
              controller: _scrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              itemCount: activitiesByWeek.length * 2 + (_hasMore ? 1 : 0),
              itemBuilder: (context, index) {
                if (index >= activitiesByWeek.length * 2) {
                  return _isLoading 
                      ? const Padding(
                          padding: EdgeInsets.all(16.0),
                          child: Center(child: CircularProgressIndicator()),
                        )
                      : const SizedBox();
                }

                if (index.isEven) {
                  final weekIndex = index ~/ 2;
                  final week = activitiesByWeek.keys.elementAt(weekIndex);
                  return _buildWeekHeader(week);
                }

                final weekIndex = (index - 1) ~/ 2;
                final weekActivities = activitiesByWeek.values.elementAt(weekIndex);
                return Column(
                  children: weekActivities.map(_buildActivityCard).toList(),
                );
              },
            ),
          );
        },
      ),
    );
  }

  Map<DateTimeRange, List<UserActivity>> _groupActivitiesByWeek(List<UserActivity> activities) {
    final Map<DateTimeRange, List<UserActivity>> result = {};

    for (final activity in activities) {
      final date = activity.timestamp.toDate();
      final start = date.subtract(Duration(days: date.weekday - 1));
      final end = start.add(const Duration(days: 6));
      final week = DateTimeRange(start: start, end: end);

      result.putIfAbsent(week, () => []).add(activity);
    }

    final sortedKeys = result.keys.toList()
      ..sort((a, b) => b.start.compareTo(a.start));
    
    final sortedMap = {
      for (var key in sortedKeys)
        key: result[key]!..sort((a, b) => b.timestamp.compareTo(a.timestamp))
    };

    return sortedMap;
  }

  Widget _buildWeekHeader(DateTimeRange week) {
    final dateFormat = DateFormat('dd MMM yyyy');
    final isCurrentWeek = _isSameWeek(week, _getCurrentWeek());

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
      margin: const EdgeInsets.only(top: 16, bottom: 8),
      decoration: BoxDecoration(
        color: isCurrentWeek ? Colors.blue.withOpacity(0.1) : Colors.grey.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Text(
            isCurrentWeek ? 'Cette semaine' : 'Semaine du ${dateFormat.format(week.start)}',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: isCurrentWeek ? Colors.blue : Colors.grey[700],
            ),
          ),
          const Spacer(),
          Text(
            '${dateFormat.format(week.start)} - ${dateFormat.format(week.end)}',
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }

  bool _isSameWeek(DateTimeRange a, DateTimeRange b) {
    return a.start.isAtSameMomentAs(b.start) && a.end.isAtSameMomentAs(b.end);
  }

  Widget _buildActivityCard(UserActivity activity) {
    final timeFormat = DateFormat('HH:mm');
    final icon = _getActionIcon(activity.actionType);
    final color = _getActionColor(activity.actionType);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _getActionText(activity),
                    style: const TextStyle(
                      fontWeight: FontWeight.w500,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    activity.elementName,
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${activity.actionType == 'view' ? 'Consulté à' : 'Action à'} ${timeFormat.format(activity.timestamp.toDate())}',
                    style: TextStyle(
                      color: Colors.grey[500],
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showFilterDialog(BuildContext context) async {
    final now = DateTime.now();
    final weeks = <DateTimeRange>[
      _getCurrentWeek(),
      DateTimeRange(
        start: now.subtract(const Duration(days: 7)),
        end: now.subtract(const Duration(days: 1)),
      ),
      DateTimeRange(
        start: now.subtract(const Duration(days: 14)),
        end: now.subtract(const Duration(days: 8)),
      ),
      DateTimeRange(
        start: now.subtract(const Duration(days: 21)),
        end: now.subtract(const Duration(days: 15)),
      ),
    ];

    final dateFormat = DateFormat('dd MMM yyyy');

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Filtrer par semaine'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: const Text('Toutes les activités'),
              leading: Radio<DateTimeRange?>(
                value: null,
                groupValue: _selectedWeek,
                onChanged: (value) {
                  setState(() => _selectedWeek = value);
                  Navigator.pop(context);
                },
              ),
            ),
            ...weeks.map((week) => ListTile(
              title: Text(_isSameWeek(week, _getCurrentWeek()) ? 'Cette semaine' : 'Semaine du ${dateFormat.format(week.start)}'),
              subtitle: Text('${dateFormat.format(week.start)} - ${dateFormat.format(week.end)}'),
              leading: Radio<DateTimeRange?>(
                value: week,
                groupValue: _selectedWeek,
                onChanged: (value) {
                  setState(() => _selectedWeek = value);
                  Navigator.pop(context);
                },
              ),
            )).toList(),
          ],
        ),
      ),
    );
  }
  IconData _getActionIcon(String actionType) {
    switch (actionType) {
      case 'create': return Icons.add_circle;
      case 'update': return Icons.edit;
      case 'delete': return Icons.delete;
      case 'view': return Icons.visibility;
      default: return Icons.notifications;
    }
  }

  Color _getActionColor(String actionType) {
    switch (actionType) {
      case 'create': return Colors.green;
      case 'update': return Colors.blue;
      case 'delete': return Colors.red;
      case 'view': return Colors.purple;
      default: return Colors.orange;
    }
  }

  String _getActionText(UserActivity activity) {
    switch (activity.actionType) {
      case 'create': return 'Nouveau ${activity.elementType} créé';
      case 'update': return '${activity.elementType} modifié';
      case 'delete': return '${activity.elementType} supprimé';
      case 'view': return '${activity.elementType} consulté';
      default: return 'Action inconnue';
    }
  }


  
}