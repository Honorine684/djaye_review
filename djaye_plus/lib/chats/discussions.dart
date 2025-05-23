
import 'package:djaye_plus/components/shared_item_bubble.dart';
import 'package:djaye_plus/notification/message_notification.dart';
import 'package:djaye_plus/notification/notification_model.dart';
import 'package:djaye_plus/pages/add_event/event_details.dart';
import 'package:djaye_plus/pages/add_lieu/location_details.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cached_network_image/cached_network_image.dart';

import 'package:timeago/timeago.dart' as timeago;

class ChatScreen extends StatefulWidget {
  final String receiverUserId;
  final String receiverUserName;
  final String? receiverPhotoUrl;
  final bool isOnline;

  const ChatScreen({
    super.key,
    required this.receiverUserId,
    required this.receiverUserName,
    this.receiverPhotoUrl,
    this.isOnline = false,
  });

  @override
  _ChatScreenState createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  
  late NotificationService _notificationService;

  String? _chatRoomId;
  bool _isLoading = true;
  bool _isSending = false;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
   _notificationService = await NotificationService.initialize();
    
    await _findOrCreateChatRoom();
    setState(() {
      _isLoading = false;
    });
    _markMessagesAsRead();

    
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _findOrCreateChatRoom() async {
    final currentUserId = _auth.currentUser?.uid;
    if (currentUserId == null) return;

    try {
      
      final querySnapshot = await _firestore
          .collection('chat_rooms')
          .where('participants', arrayContains: currentUserId)
          .get();

      String? existingChatRoomId;

      for (var doc in querySnapshot.docs) {
        final List<String> participants = List<String>.from(doc.data()['participants'] ?? []);
        if (participants.contains(widget.receiverUserId)) {
          existingChatRoomId = doc.id;
          break;
        }
      }

      if (existingChatRoomId != null) {
        setState(() {
          _chatRoomId = existingChatRoomId;
        });
      } else {
        
        final chatRoomRef = _firestore.collection('chat_rooms').doc();
        final currentUserDoc = await _firestore.collection('users').doc(currentUserId).get();
        final currentUserData = currentUserDoc.data() ?? {};
        
        final String currentUserName = currentUserData['pseudo'] ?? 
                                      '${currentUserData['prenom'] ?? ''} ${currentUserData['nom'] ?? ''}'.trim();

        await chatRoomRef.set({
          'participants': [currentUserId, widget.receiverUserId],
          'participantRoles': {
            currentUserId: 'user',
            widget.receiverUserId: 'user',
          },
          'participantNames': {
            currentUserId: currentUserName,
            widget.receiverUserId: widget.receiverUserName,
          },
          'participantPhotos': {
            currentUserId: currentUserData['photo'] ?? '',
            widget.receiverUserId: widget.receiverPhotoUrl ?? '',
          },
          'createdAt': FieldValue.serverTimestamp(),
          'lastActivity': FieldValue.serverTimestamp(),
          'isGroup': false,
        });

        setState(() {
          _chatRoomId = chatRoomRef.id;
        });
      }
    } catch (e) {
      print('Erreur lors de la recherche/création de salle de chat: $e');
    }
  }

Future<void> _sendMessage() async {
  if (_chatRoomId == null || _messageController.text.trim().isEmpty || _isSending) {
    return;
  }

  final messageText = _messageController.text.trim();
  _messageController.clear();

  setState(() {
    _isSending = true;
  });

  try {
    final currentUser = _auth.currentUser;
    if (currentUser == null) return;

    final userDoc = await _firestore.collection('users').doc(currentUser.uid).get();
    if (!userDoc.exists) return;

    final userData = userDoc.data()!;
    final String userName = userData['pseudo'] ?? 
                          '${userData['prenom'] ?? ''} ${userData['nom'] ?? ''}'.trim();

    // Envoyer le message normalement
    await _firestore
        .collection('chat_rooms')
        .doc(_chatRoomId)
        .collection('messages')
        .add({
      'senderId': currentUser.uid,
      'senderName': userName,
      'receiverId': widget.receiverUserId,
      'messageText': messageText,
      'timestamp': FieldValue.serverTimestamp(),
      'type': 'text',
      'readBy': [currentUser.uid],
    });

    // Mettre à jour la dernière activité
    await _firestore.collection('chat_rooms').doc(_chatRoomId).update({
      'lastActivity': FieldValue.serverTimestamp(),
      'lastMessage': {
        'senderId': currentUser.uid,
        'text': messageText,
        'timestamp': FieldValue.serverTimestamp(),
        'type': 'text',
        'readBy': [currentUser.uid],
      },
    });

    final messageNotificationHandler = await MessageNotificationHandler.initialize();
    await messageNotificationHandler.sendMessageNotificationIfNeeded(
      chatRoomId: _chatRoomId!,
      receiverId: widget.receiverUserId,
      messageText: messageText,
      contentType: 'text',
    );

    if (mounted) {
      _scrollToBottom();
    }
  } catch (e) {
    print('Erreur lors de l\'envoi du message: $e');
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Échec de l\'envoi du message')),
      );
    }
  } finally {
    if (mounted) {
      setState(() {
        _isSending = false;
      });
    }
  }
}

void _scrollToBottom() {
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  });
}

Future<void> shareItem({
  required String itemType,
  required String itemId,
  required String itemName,
  String? itemImageUrl,
  String? messageText,
}) async {
  if (_chatRoomId == null || _isSending) {
    return;
  }

  setState(() {
    _isSending = true;
  });

  try {
    final currentUser = _auth.currentUser;
    if (currentUser == null) return;

    final userDoc = await _firestore.collection('users').doc(currentUser.uid).get();
    if (!userDoc.exists) return;

    final userData = userDoc.data()!;
    final String userName = userData['pseudo'] ?? 
                          '${userData['prenom'] ?? ''} ${userData['nom'] ?? ''}'.trim();

    // Créer les données de partage
    final shareData = {
      'itemType': itemType, // 'place' ou 'event'
      'itemId': itemId,
      'itemName': itemName,
      'itemImageUrl': itemImageUrl,
    };

    // Ajouter le message de partage
    await _firestore
        .collection('chat_rooms')
        .doc(_chatRoomId)
        .collection('messages')
        .add({
      'senderId': currentUser.uid,
      'senderName': userName,
      'receiverId': widget.receiverUserId,
      'messageText': messageText ?? '',
      'timestamp': FieldValue.serverTimestamp(),
      'type': 'share',
      'shareData': shareData,
      'readBy': [currentUser.uid],
    });

    // Mettre à jour la dernière activité
    await _firestore.collection('chat_rooms').doc(_chatRoomId).update({
      'lastActivity': FieldValue.serverTimestamp(),
      'lastMessage': {
        'senderId': currentUser.uid,
        'text': itemType == 'place' ? 'A partagé un lieu avec vous' : 'A partagé un événement avec vous',
        'timestamp': FieldValue.serverTimestamp(),
        'type': 'share',
        'readBy': [currentUser.uid],
      },
    });

    final messageNotificationHandler = await MessageNotificationHandler.initialize();
    await messageNotificationHandler.sendMessageNotificationIfNeeded(
      chatRoomId: _chatRoomId!,
      receiverId: widget.receiverUserId,
      messageText: itemType == 'place' 
          ? 'Vous a partagé un lieu: $itemName' 
          : 'Vous a partagé un événement: $itemName',
      contentType: 'share',
    );

    if (mounted) {
      _scrollToBottom();
    }
  } catch (e) {
    print('Erreur lors du partage: $e');
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Échec du partage')),
      );
    }
  } finally {
    if (mounted) {
      setState(() {
        _isSending = false;
      });
    }
  }
}

  Future<void> _markMessagesAsRead() async {
    if (_chatRoomId == null) return;

    final currentUserId = _auth.currentUser?.uid;
    if (currentUserId == null) return;

    try {
      
      final unreadMessagesSnapshot = await _firestore
          .collection('chat_rooms')
          .doc(_chatRoomId)
          .collection('messages')
          .where('senderId', isEqualTo: widget.receiverUserId)
          .where('readBy', arrayContains: currentUserId, isEqualTo: false)
          .get();

      final batch = _firestore.batch();

      for (var doc in unreadMessagesSnapshot.docs) {
        List<String> readBy = List<String>.from(doc.data()['readBy'] ?? []);
        if (!readBy.contains(currentUserId)) {
          readBy.add(currentUserId);
          batch.update(doc.reference, {'readBy': readBy});
        }
      }

      
      final chatRoomDoc = await _firestore.collection('chat_rooms').doc(_chatRoomId).get();
      final lastMessage = chatRoomDoc.data()?['lastMessage'];
      
      if (lastMessage != null && lastMessage['senderId'] == widget.receiverUserId) {
        List<String> readBy = List<String>.from(lastMessage['readBy'] ?? []);
        if (!readBy.contains(currentUserId)) {
          readBy.add(currentUserId);
          batch.update(
            _firestore.collection('chat_rooms').doc(_chatRoomId), 
            {'lastMessage.readBy': readBy}
          );
        }
      }

      await batch.commit();
    } catch (e) {
      print('Erreur lors du marquage des messages comme lus: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: Theme.of(context).colorScheme.primary.withOpacity(0.1),
              backgroundImage: widget.receiverPhotoUrl != null && widget.receiverPhotoUrl!.isNotEmpty
                  ? CachedNetworkImageProvider(widget.receiverPhotoUrl!)
                  : null,
              child: widget.receiverPhotoUrl == null || widget.receiverPhotoUrl!.isEmpty
                  ? Icon(
                      Icons.person,
                      color: Theme.of(context).colorScheme.primary,
                      size: 18,
                    )
                  : null,
            ),
            SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  widget.receiverUserName,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  widget.isOnline ? 'En ligne' : 'Hors ligne',
                  style: TextStyle(
                    fontSize: 12,
                    color: widget.isOnline ? Colors.green : Colors.grey,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.more_vert),
            onPressed: () {
              
            },
          ),
        ],
      ),
      body: Column(
        children: [
          
          Expanded(
            child: _buildMessageList(),
          ),
          
          
          _buildInputField(),
        ],
      ),
    );
  }

  Widget _buildMessageList() {
    if (_isLoading || _chatRoomId == null) {
      return Center(
        child: CircularProgressIndicator(),
      );
    }

    return StreamBuilder<QuerySnapshot>(
      stream: _firestore
          .collection('chat_rooms')
          .doc(_chatRoomId)
          .collection('messages')
          .orderBy('timestamp', descending: false)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Text('Une erreur est survenue'),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(
            child: CircularProgressIndicator(),
          );
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return Center(
            child: Text('Aucun message. Commencez à discuter!'),
          );
        }

        final messages = snapshot.data!.docs;
        
        
        _markMessagesAsRead();

        return ListView.builder(
          controller: _scrollController,
          padding: EdgeInsets.all(16),
          itemCount: messages.length,
          itemBuilder: (context, index) {
            final message = messages[index].data() as Map<String, dynamic>;
            final senderId = message['senderId'];
            final isFromCurrentUser = senderId == _auth.currentUser?.uid;
            final timestamp = message['timestamp'] as Timestamp? ?? Timestamp.now();
            
            return _buildMessageBubble(message, isFromCurrentUser, timestamp);
          },
        );
      },
    );
  }

  Widget _buildMessageBubble(
    Map<String, dynamic> message, 
    bool isFromCurrentUser, 
    Timestamp timestamp
  ) {
    
    if (message['type'] == 'share') {
      final shareData = message['shareData'];
      final messageText = message['messageText'] ?? '';
      final time = _formatMessageTime(timestamp);
      
      return SharedItemBubble(
        shareData: shareData,
        isFromCurrentUser: isFromCurrentUser,
        message: messageText,
        time: time,
        onItemTap: () => _navigateToSharedItem(shareData),
      );
    }
    
    
    final messageText = message['messageText'] ?? '';
    final time = _formatMessageTime(timestamp);

    return Align(
      alignment: isFromCurrentUser ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        child: Container(
          margin: EdgeInsets.only(bottom: 16),
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: isFromCurrentUser
                ? Theme.of(context).colorScheme.primary.withOpacity(0.1)
                : Colors.grey.withOpacity(0.1),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isFromCurrentUser
                  ? Theme.of(context).colorScheme.primary.withOpacity(0.2)
                  : Colors.grey.withOpacity(0.2),
              width: 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                messageText,
                style: TextStyle(
                  fontSize: 15,
                  color: isFromCurrentUser
                      ? Theme.of(context).colorScheme.primary
                      : Theme.of(context).textTheme.bodyMedium?.color,
                ),
              ),
              SizedBox(height: 4),
              Align(
                alignment: Alignment.bottomRight,
                child: Text(
                  time,
                  style: TextStyle(
                    fontSize: 10,
                    color: Colors.grey[600],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatMessageTime(Timestamp timestamp) {
    final date = timestamp.toDate();
    return timeago.format(date, locale: 'fr');
  }
 void _viewLocationDetailsAlternative(String id) async {
  try {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    final doc = await FirebaseFirestore.instance.collection('lieux').doc(id).get();
    
    if (!mounted) return;
    Navigator.of(context).pop();

    if (doc.exists) {
      final locationData = doc.data() as Map<String, dynamic>;
      locationData['id'] = doc.id; 
      
      print('=== DONNÉES RÉCUPÉRÉES (ALTERNATIVE) ===');
      print('ID: $id');
      print('Données complètes: $locationData');
      print('Nom: ${locationData['nom']}');
      print('Description: ${locationData['description']}');
      print('Catégorie: ${locationData['categorieNom']}');
      print('Ville: ${locationData['ville']}');
      print('Adresse: ${locationData['adresse']}');
      print('Téléphone: ${locationData['numeroTelephone']}');
      print('Horaires: ${locationData['heureOuverture']}');
      print('Prix: ${locationData['prixEntree']}');
      print('Menu: ${locationData['disponibiliteMenu']}');
      print('Images: ${locationData['images']}');
      print('Vidéos: ${locationData['videos']}');
      print('Équipements: ${locationData['equipements']}');
      print('Tags: ${locationData['tags']}');
      print('=======================================');
      
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => LocationDetailScreen(location: locationData),
        ),
      );
    } else {
      print('ERROR: Document n\'existe pas pour l\'ID: $id');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ce lieu n\'existe pas ou a été supprimé'),
          backgroundColor: Colors.red,
        ),
      );
    }
  } catch (e) {
    print('ERROR dans _viewLocationDetailsAlternative: $e');
    if (!mounted) return;
    Navigator.of(context).pop();
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Erreur: ${e.toString()}'),
        backgroundColor: Colors.red,
      ),
    );
  }
}
void _viewEventDetailsAlternative(String id) async {
  try {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    final doc = await FirebaseFirestore.instance.collection('evenements').doc(id).get();
    
    if (!mounted) return;
    Navigator.of(context).pop();

    if (doc.exists) {
      final eventData = doc.data() as Map<String, dynamic>;
      eventData['id'] = doc.id; 
      
   
      
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => EventDetailsPage(event: eventData,),
        ),
      );
    } else {
      print('ERROR: Document n\'existe pas pour l\'ID: $id');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ce evenement n\'existe pas ou a été supprimé'),
          backgroundColor: Colors.red,
        ),
      );
    }
  } catch (e) {
    print('ERROR dans _viewEventDetailsAlternative: $e');
    if (!mounted) return;
    Navigator.of(context).pop();
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Erreur: ${e.toString()}'),
        backgroundColor: Colors.red,
      ),
    );
  }
}
  void _navigateToSharedItem(Map<String, dynamic> shareData) {
    final itemType = shareData['itemType'];
    final itemId = shareData['itemId'];
    
    if (itemType == 'place') {
     _viewLocationDetailsAlternative(itemId);
    } else if (itemType == 'event') {
      _viewEventDetailsAlternative(itemId);
    }
  }

  Widget _buildInputField() {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 5,
            offset: Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            IconButton(
              icon: Icon(Icons.add_circle_outline),
              onPressed: () {
                
              },
            ),
            Expanded(
              child: TextField(
                controller: _messageController,
                decoration: InputDecoration(
                  hintText: 'Tapez un message...',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(20),
                    borderSide: BorderSide.none,
                  ),
                  filled: true,
                  fillColor: Colors.grey.withOpacity(0.1),
                  contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                ),
                textCapitalization: TextCapitalization.sentences,
                maxLines: null,
              ),
            ),
            SizedBox(width: 8),
            Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Theme.of(context).colorScheme.primary,
              ),
              child: IconButton(
                icon: Icon(
                  _isSending ? Icons.hourglass_empty : Icons.send,
                  color: Colors.white,
                ),
                onPressed: _isSending ? null : _sendMessage,
              ),
            ),
          ],
        ),
      ),
    );
  }
}