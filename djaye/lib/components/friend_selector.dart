import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';


class FriendSelectorDialog extends StatefulWidget {
  final String itemId;
  final String itemType;
  final String itemName;
  
  const FriendSelectorDialog({
    Key? key,
    required this.itemId,
    required this.itemType,
    required this.itemName,
  }) : super(key: key);
  
  @override
  _FriendSelectorDialogState createState() => _FriendSelectorDialogState();
}

class _FriendSelectorDialogState extends State<FriendSelectorDialog> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final TextEditingController _messageController = TextEditingController();
  
  List<Map<String, dynamic>> _friends = [];
  Set<String> _selectedFriendIds = {};
  bool _isLoading = true;
  bool _isSending = false;
  bool _hasError = false;
  
  @override
  void initState() {
    super.initState();
    _loadFriends();
  }
  
  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }
  
  Future<void> _loadFriends() async {
    setState(() {
      _isLoading = true;
      _hasError = false;
    });
    
    try {
      final currentUserId = _auth.currentUser?.uid;
      if (currentUserId == null) {
        setState(() {
          _isLoading = false;
          _hasError = true;
        });
        return;
      }
      
      
      final friendshipsSnapshot = await _firestore
          .collection('friendships')
          .where('users', arrayContains: currentUserId)
          .where('status', isEqualTo: 'accepted')
          .get();
      
      List<Map<String, dynamic>> friends = [];
      
      for (var doc in friendshipsSnapshot.docs) {
        final data = doc.data();
        final List<String> users = List<String>.from(data['users']);
        
        
        final friendId = users.firstWhere((id) => id != currentUserId);
        
        
        final friendDoc = await _firestore.collection('users').doc(friendId).get();
        if (!friendDoc.exists) continue;
        
        final friendData = friendDoc.data()!;
        final String name = friendData['pseudo'] ?? 
                          '${friendData['prenom']} ${friendData['nom']}';
        final String photoUrl = friendData['photo'] ?? '';
        
        
        DocumentSnapshot? statusDoc;
        try {
          statusDoc = await _firestore.collection('users_status').doc(friendId).get();
        } catch (e) {
          print('Erreur lors de la récupération du statut: $e');
        }
        
        final bool isOnline = statusDoc != null && statusDoc.exists
            ? (statusDoc.data() as Map<String, dynamic>)['isOnline'] ?? false
            : false;
        
        friends.add({
          'id': friendId,
          'name': name,
          'avatar': photoUrl,
          'isOnline': isOnline,
        });
      }
      
      
      friends.sort((a, b) {
        if (a['isOnline'] && !b['isOnline']) return -1;
        if (!a['isOnline'] && b['isOnline']) return 1;
        return a['name'].compareTo(b['name']);
      });
      
      setState(() {
        _friends = friends;
        _isLoading = false;
      });
    } catch (e) {
      print('Erreur lors du chargement des amis: $e');
      setState(() {
        _isLoading = false;
        _hasError = true;
      });
    }
  }
  
  Future<void> _shareWithSelectedFriends() async {
    if (_selectedFriendIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Veuillez sélectionner au moins un ami'))
      );
      return;
    }
    
    setState(() {
      _isSending = true;
    });
    
    try {
      
      final feedbackService = FeedbackService();
      
      final success = await feedbackService.shareWithFriends(
        widget.itemId,
        widget.itemType,
        _selectedFriendIds.toList(),
        _messageController.text,
      );
      
      if (success) {
        Navigator.pop(context, true);
        
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Partagé avec ${_selectedFriendIds.length} ami(s)'),
            backgroundColor: Colors.green,
          )
        );
      } else {
        setState(() {
          _isSending = false;
        });
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Échec du partage. Veuillez réessayer.'),
            backgroundColor: Colors.red,
          )
        );
      }
    } catch (e) {
      print('Erreur lors du partage: $e');
      setState(() {
        _isSending = false;
      });
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Une erreur s\'est produite'),
          backgroundColor: Colors.red,
        )
      );
    }
  }
  
  void _toggleFriendSelection(String friendId) {
    setState(() {
      if (_selectedFriendIds.contains(friendId)) {
        _selectedFriendIds.remove(friendId);
      } else {
        _selectedFriendIds.add(friendId);
      }
    });
  }
  
  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Container(
        width: double.maxFinite,
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.7,
        ),
        padding: EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildHeader(),
            SizedBox(height: 16),
            _buildItemPreview(),
            SizedBox(height: 16),
            _buildMessageField(),
            SizedBox(height: 16),
            Expanded(
              child: _buildFriendsList(),
            ),
            SizedBox(height: 16),
            _buildActionButtons(),
          ],
        ),
      ),
    );
  }
  
  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Partager avec des amis',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            IconButton(
              icon: Icon(Icons.close),
              onPressed: () => Navigator.pop(context),
              padding: EdgeInsets.zero,
              constraints: BoxConstraints(),
            ),
          ],
        ),
        SizedBox(height: 4),
        Text(
          'Sélectionnez les amis avec qui vous souhaitez partager',
          style: TextStyle(
            fontSize: 14,
            color: Colors.grey[600],
          ),
        ),
      ],
    );
  }
  
  Widget _buildItemPreview() {
    return Container(
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(
            widget.itemType == 'place' ? Icons.place : Icons.event,
            color: Theme.of(context).colorScheme.primary,
          ),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.itemName,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  widget.itemType == 'place' ? 'Lieu' : 'Événement',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildMessageField() {
    return TextField(
      controller: _messageController,
      maxLines: 2,
      maxLength: 200,
      decoration: InputDecoration(
        hintText: 'Ajouter un message (facultatif)',
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        contentPadding: EdgeInsets.all(12),
      ),
    );
  }
  
  Widget _buildFriendsList() {
    if (_isLoading) {
      return Center(child: CircularProgressIndicator());
    }
    
    if (_hasError) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 48,
              color: Colors.red[300],
            ),
            SizedBox(height: 16),
            Text(
              'Une erreur s\'est produite',
              style: TextStyle(color: Colors.red[300]),
            ),
            SizedBox(height: 8),
            ElevatedButton(
              onPressed: _loadFriends,
              child: Text('Réessayer'),
            ),
          ],
        ),
      );
    }
    
    if (_friends.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.people_outline,
              size: 48,
              color: Colors.grey[400],
            ),
            SizedBox(height: 16),
            Text(
              'Vous n\'avez pas encore d\'amis',
              style: TextStyle(color: Colors.grey[600]),
            ),
          ],
        ),
      );
    }
    
    return ListView.builder(
      shrinkWrap: true,
      itemCount: _friends.length,
      itemBuilder: (context, index) {
        final friend = _friends[index];
        final isSelected = _selectedFriendIds.contains(friend['id']);
        
        return CheckboxListTile(
          value: isSelected,
          onChanged: (_) => _toggleFriendSelection(friend['id']),
          title: Text(
            friend['name'],
            style: TextStyle(
              fontWeight: FontWeight.w500,
            ),
          ),
          secondary: Stack(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                backgroundImage: friend['avatar'].isNotEmpty 
                    ? CachedNetworkImageProvider(friend['avatar'])
                    : null,
                child: friend['avatar'].isEmpty
                    ? Icon(
                        Icons.person,
                        color: Theme.of(context).colorScheme.primary,
                      )
                    : null,
              ),
              if (friend['isOnline'])
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: Colors.green,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white,
                        width: 2,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          activeColor: Theme.of(context).colorScheme.primary,
          checkColor: Colors.white,
          controlAffinity: ListTileControlAffinity.leading,
          contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        );
      },
    );
  }
  
  Widget _buildActionButtons() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        TextButton(
          onPressed: _isSending ? null : () => Navigator.pop(context),
          child: Text('Annuler'),
        ),
        SizedBox(width: 16),
        ElevatedButton(
          onPressed: _isSending ? null : _shareWithSelectedFriends,
          style: ElevatedButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.primary,
            foregroundColor: Colors.white,
            padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
          ),
          child: _isSending
              ? SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                )
              : Text('Partager'),
        ),
      ],
    );
  }
}


Future<bool?> showFriendSelectorDialog(
  BuildContext context, {
  required String itemId,
  required String itemType,
  required String itemName,
}) {
  return showDialog<bool>(
    context: context,
    builder: (context) => FriendSelectorDialog(
      itemId: itemId,
      itemType: itemType,
      itemName: itemName,
    ),
  );
}


