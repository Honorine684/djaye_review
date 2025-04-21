import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

class ChatRoomModel extends Equatable {
  final String id;
  final List<String> participants;
  final Map<String, String> participantRoles;
  final DateTime createdAt;
  final DateTime lastActivity;
  final Map<String, dynamic>? lastMessage;
  final bool isGroup;
  final String? groupName;
  final String? groupPhotoUrl;
  
  const ChatRoomModel({
    required this.id,
    required this.participants,
    required this.participantRoles,
    required this.createdAt,
    required this.lastActivity,
    this.lastMessage,
    this.isGroup = false,
    this.groupName,
    this.groupPhotoUrl,
  });
  
  ChatRoomModel copyWith({
    String? id,
    List<String>? participants,
    Map<String, String>? participantRoles,
    DateTime? createdAt,
    DateTime? lastActivity,
    Map<String, dynamic>? lastMessage,
    bool? isGroup,
    String? groupName,
    String? groupPhotoUrl,
  }) {
    return ChatRoomModel(
      id: id ?? this.id,
      participants: participants ?? this.participants,
      participantRoles: participantRoles ?? this.participantRoles,
      createdAt: createdAt ?? this.createdAt,
      lastActivity: lastActivity ?? this.lastActivity,
      lastMessage: lastMessage ?? this.lastMessage,
      isGroup: isGroup ?? this.isGroup,
      groupName: groupName ?? this.groupName,
      groupPhotoUrl: groupPhotoUrl ?? this.groupPhotoUrl,
    );
  }
  
  factory ChatRoomModel.fromMap(Map<String, dynamic> map, String docId) {
    return ChatRoomModel(
      id: docId,
      participants: List<String>.from(map['participants'] ?? []),
      participantRoles: Map<String, String>.from(map['participantRoles'] ?? {}),
      createdAt: (map['createdAt'] as Timestamp).toDate(),
      lastActivity: (map['lastActivity'] as Timestamp).toDate(),
      lastMessage: map['lastMessage'],
      isGroup: map['isGroup'] ?? false,
      groupName: map['groupName'],
      groupPhotoUrl: map['groupPhotoUrl'],
    );
  }
  
  Map<String, dynamic> toMap() {
    return {
      'participants': participants,
      'participantRoles': participantRoles,
      'createdAt': Timestamp.fromDate(createdAt),
      'lastActivity': Timestamp.fromDate(lastActivity),
      'lastMessage': lastMessage,
      'isGroup': isGroup,
      'groupName': groupName,
      'groupPhotoUrl': groupPhotoUrl,
    };
  }
  
  String getChatName(String currentUserId) {
    if (isGroup) {
      return groupName ?? 'Groupe';
    } else {
      return participants.firstWhere(
        (id) => id != currentUserId,
        orElse: () => 'Conversation',
      );
    }
  }
  
  String? getChatPhotoUrl(String currentUserId) {
    if (isGroup) {
      return groupPhotoUrl;
    }
    return null; 
  }
  
  @override
  List<Object?> get props => [
    id,
    participants,
    participantRoles,
    createdAt,
    lastActivity,
    lastMessage,
    isGroup,
    groupName,
    groupPhotoUrl,
  ];
}