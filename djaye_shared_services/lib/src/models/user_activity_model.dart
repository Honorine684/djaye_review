import 'package:cloud_firestore/cloud_firestore.dart';

class UserActivity {
  final String id;
  final String elementId;
  final String elementName;
  final String actionType; 
  final String elementType; 
  final Timestamp timestamp;
  final String userId;

  UserActivity({
    required this.id,
    required this.elementId,
    required this.elementName,
    required this.actionType,
    required this.elementType,
    required this.timestamp,
    required this.userId,
  });

  factory UserActivity.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return UserActivity(
      id: doc.id,
      elementId: data['elementId'],
      elementName: data['elementName'],
      actionType: data['actionType'],
      elementType: data['elementType'],
      timestamp: data['timestamp'],
      userId: data['userId'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'elementId': elementId,
      'elementName': elementName,
      'actionType': actionType,
      'elementType': elementType,
      'timestamp': timestamp,
      'userId': userId,
    };
  }
}