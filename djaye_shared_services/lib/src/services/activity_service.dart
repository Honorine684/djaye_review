import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:djaye_shared_services/src/models/user_activity_model.dart';
import 'package:flutter/src/material/date.dart';

class ActivityService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final String _collectionName = 'activities';

  Future<void> addActivity({
    required String elementId,
    required String elementName,
    required String actionType,
    required String elementType,
    required String userId,
  }) async {
    await _firestore.collection(_collectionName).add({
      'elementId': elementId,
      'elementName': elementName,
      'actionType': actionType,
      'elementType': elementType,
      'timestamp': Timestamp.now(),
      'userId': userId,
    });
  }

  Stream<List<UserActivity>> getRecentActivities({int limit = 5}) {
    return _firestore
        .collection(_collectionName)
        .orderBy('timestamp', descending: true)
        .limit(limit)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => UserActivity.fromFirestore(doc))
            .toList());
  }
Stream<List<UserActivity>> getAllActivities({DateTimeRange? dateRange}) {
  return _firestore
      .collection(_collectionName)
      .orderBy('timestamp', descending: true)
      .snapshots()
      .map((snapshot) => snapshot.docs
          .map((doc) => UserActivity.fromFirestore(doc))
          .toList());
}

Future<List<QueryDocumentSnapshot>> getActivitiesPaginated({
  DocumentSnapshot? lastDocument,
  required int limit, DateTimeRange? dateRange,
}) async {
  Query query = _firestore
      .collection(_collectionName)
      .orderBy('timestamp', descending: true)
      .limit(limit);

  if (lastDocument != null) {
    query = query.startAfterDocument(lastDocument);
  }

  final snapshot = await query.get();
  return snapshot.docs;
}
}