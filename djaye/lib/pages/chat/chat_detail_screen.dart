import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';
import 'package:intl/intl.dart';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:djaye/components/glassmorphic_container.dart';
import 'package:djaye/providers/theme_constants.dart';

class ChatDetailScreen extends StatefulWidget {
  final String chatId;
  final String recipientId;
  final String recipientName;
  final String? recipientAvatar;
  final bool isGroup;

  const ChatDetailScreen({
    Key? key,
    required this.chatId,
    required this.recipientId,
    required this.recipientName,
    this.recipientAvatar = '',
    this.isGroup = false,
  }) : super(key: key);

  @override
  _ChatDetailScreenState createState() => _ChatDetailScreenState();
}

class _ChatDetailScreenState extends State<ChatDetailScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final ImagePicker _imagePicker = ImagePicker();
  
  String _currentUserId = '';
  String _userName = '';
  bool _isOnline = false;
  String _isTyping = '';
  bool _isSending = false;
  File? _selectedImage;

  @override
  void initState() {
    super.initState();
    _getCurrentUserInfo();
    _markMessagesAsRead();
    _listenForOnlineStatus();
    _listenForTypingStatus();
  }
  
  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _getCurrentUserInfo() async {
    final currentUser = Auth().currentUser;
    if (currentUser != null) {
      setState(() {
        _currentUserId = currentUser.uid;
      });
      
      try {
        final userDoc = await _firestore.collection('users').doc(_currentUserId).get();
        if (userDoc.exists) {
          final userData = userDoc.data()!;
          setState(() {
            _userName = userData['pseudo'] ?? '${userData['prenom']} ${userData['nom']}';
          });
        }
      } catch (e) {
        print('Erreur lors de la récupération des infos utilisateur: $e');
      }
    }
  }
  
  Future<void> _markMessagesAsRead() async {
    try {
      final messagesQuery = await _firestore
          .collection('chat_rooms')
          .doc(widget.chatId)
          .collection('messages')
          .where('senderId', isEqualTo: widget.recipientId)
          .where('readBy', arrayContains: _currentUserId, isEqualTo: false)
          .get();
      
      for (final doc in messagesQuery.docs) {
        await doc.reference.update({
          'readBy': FieldValue.arrayUnion([_currentUserId]),
        });
      }
    } catch (e) {
      print('Erreur lors du marquage des messages comme lus: $e');
    }
  }
  
  void _listenForOnlineStatus() {
    _firestore
        .collection('users_status')
        .doc(widget.recipientId)
        .snapshots()
        .listen((doc) {
      if (doc.exists) {
        setState(() {
          _isOnline = doc.data()?['isOnline'] ?? false;
        });
      }
    });
  }
  
  void _listenForTypingStatus() {
    _firestore
        .collection('users_status')
        .doc(widget.recipientId)
        .snapshots()
        .listen((doc) {
      if (doc.exists) {
        final isTyping = doc.data()?['isTyping'] ?? false;
        final typingTo = doc.data()?['typingTo'];
        
        setState(() {
          _isTyping = (isTyping && typingTo == _currentUserId) ? 'est en train d\'écrire...' : '';
        });
      }
    });
  }
  
  void _updateTypingStatus(bool isTyping) {
    _firestore.collection('users_status').doc(_currentUserId).update({
      'isTyping': isTyping,
      'typingTo': isTyping ? widget.recipientId : null,
    });
  }
  
  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty && _selectedImage == null) return;
    
    setState(() {
      _isSending = true;
    });
    
    try {
      final timestamp = FieldValue.serverTimestamp();
      final Map<String, dynamic> messageData = {
        'senderId': _currentUserId,
        'senderName': _userName,
        'receiverId': widget.recipientId,
        'messageText': text,
        'createdAt': timestamp,
        'readBy': [_currentUserId],
      };
      
      if (_selectedImage != null) {
        final uploadedUrl = await _uploadImage(_selectedImage!);
        
        if (uploadedUrl != null) {
          messageData['imageUrl'] = uploadedUrl;
        }
      }
      
      await _firestore
          .collection('chat_rooms')
          .doc(widget.chatId)
          .collection('messages')
          .add(messageData);
      
      await _firestore
          .collection('chat_rooms')
          .doc(widget.chatId)
          .update({
            'lastMessage': {
              'text': text.isNotEmpty ? text : '📷 Image',
              'senderId': _currentUserId,
              'timestamp': timestamp,
            },
            'lastActivity': timestamp,
          });
      
      _messageController.clear();
      setState(() {
        _selectedImage = null;
        _isSending = false;
      });
      
      _scrollToBottom();
      _updateTypingStatus(false);
    } catch (e) {
      print('Erreur lors de l\'envoi du message: $e');
      setState(() {
        _isSending = false;
      });
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur lors de l\'envoi du message')),
      );
    }
  }
  
  Future<String?> _uploadImage(File image) async {
    try {
      final cloudinaryService = CloudinaryService();
      final urls = await cloudinaryService.uploadImages([image]);
      
      if (urls.isNotEmpty) {
        return urls.first;
      }
      return null;
    } catch (e) {
      print('Erreur lors de l\'upload de l\'image: $e');
      return null;
    }
  }
  
  Future<void> _pickImage() async {
    try {
      final pickedFile = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 70,
      );
      
      if (pickedFile != null) {
        setState(() {
          _selectedImage = File(pickedFile.path);
        });
      }
    } catch (e) {
      print('Erreur lors de la sélection de l\'image: $e');
    }
  }
  
  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      Future.delayed(Duration(milliseconds: 100), () {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      });
    }
  }
  
  String _formatTime(Timestamp? timestamp) {
    if (timestamp == null) return '';
    
    final dateTime = timestamp.toDate();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final messageDate = DateTime(dateTime.year, dateTime.month, dateTime.day);
    
    if (messageDate == today) {
      return DateFormat('HH:mm').format(dateTime);
    } else {
      return DateFormat('dd/MM HH:mm').format(dateTime);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    
    return Scaffold(
      appBar: AppBar(
        backgroundColor: isDarkMode ? DjayeColors.darkSurface : DjayeColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        titleSpacing: 0,
        title: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: Colors.white.withOpacity(0.2),
              backgroundImage: widget.recipientAvatar != null && widget.recipientAvatar!.isNotEmpty
                  ? CachedNetworkImageProvider(widget.recipientAvatar!)
                  : null,
              child: (widget.recipientAvatar == null || widget.recipientAvatar!.isEmpty)
                  ? Icon(
                      widget.isGroup ? Icons.group : Icons.person,
                      color: Colors.white,
                      size: 18,
                    )
                  : null,
            ),
            SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.recipientName,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (_isTyping.isNotEmpty)
                    Text(
                      _isTyping,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.normal,
                      ),
                    )
                  else if (!widget.isGroup)
                    Text(
                      _isOnline ? 'En ligne' : 'Hors ligne',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.normal,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.video_call_outlined),
            onPressed: () {
              // Fonctionnalité d'appel vidéo
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Appel vidéo - Fonctionnalité à venir')),
              );
            },
          ),
          IconButton(
            icon: Icon(Icons.call_outlined),
            onPressed: () {
              // Fonctionnalité d'appel audio
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Appel audio - Fonctionnalité à venir')),
              );
            },
          ),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isDarkMode 
                ? [
                    DjayeColors.darkBackground,
                    DjayeColors.darkBackground.withOpacity(0.95),
                  ] 
                : [
                    DjayeColors.lightBackground.withOpacity(0.8),
                    DjayeColors.lightBackground,
                  ],
          ),
        ),
        child: Column(
          children: [
            // Liste des messages
            Expanded(
              child: _buildMessagesList(),
            ),
            
            // Affichage de l'image sélectionnée
            if (_selectedImage != null)
              Container(
                padding: EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: isDarkMode ? DjayeColors.darkSurface : Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 4,
                      offset: Offset(0, -2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.file(
                            _selectedImage!,
                            height: 100,
                            width: 100,
                            fit: BoxFit.cover,
                          ),
                        ),
                        Positioned(
                          top: 0,
                          right: 0,
                          child: GestureDetector(
                            onTap: () {
                              setState(() {
                                _selectedImage = null;
                              });
                            },
                            child: Container(
                              padding: EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: Colors.black.withOpacity(0.7),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.close,
                                color: Colors.white,
                                size: 16,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            
            // Zone de saisie des messages
            GlassmorphicContainer(
              blur: 10,
              opacity: isDarkMode ? 0.2 : 0.1,
              color: isDarkMode ? Colors.black : Colors.white,
              borderRadius: 0,
              borderWidth: 0,
              borderColor: Colors.transparent,
              padding: EdgeInsets.symmetric(horizontal: 8.0, vertical: 8.0),
              child: Row(
                children: [
                  // Bouton pour choisir une image
                  IconButton(
                    icon: Icon(Icons.image),
                    color: DjayeColors.secondary,
                    onPressed: _pickImage,
                  ),
                  
                  // Champ de texte
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: isDarkMode 
                            ? DjayeColors.darkSurface.withOpacity(0.5) 
                            : Colors.grey.shade200.withOpacity(0.7),
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: TextField(
                        controller: _messageController,
                        decoration: InputDecoration(
                          hintText: 'Écrire un message...',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24),
                            borderSide: BorderSide.none,
                          ),
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                        ),
                        maxLines: null,
                        textCapitalization: TextCapitalization.sentences,
                        onChanged: (text) {
                          _updateTypingStatus(text.isNotEmpty);
                        },
                      ),
                    ),
                  ),
                  
                  // Bouton d'envoi
                  Container(
                    width: 45,
                    height: 45,
                    margin: EdgeInsets.only(left: 8),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [DjayeColors.primary, DjayeColors.secondary],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: DjayeColors.primary.withOpacity(0.3),
                          blurRadius: 10,
                          spreadRadius: 0,
                        ),
                      ],
                    ),
                    child: IconButton(
                      icon: _isSending 
                          ? SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Icon(Icons.send, size: 20),
                      color: Colors.white,
                      onPressed: _isSending ? null : _sendMessage,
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
  
  Widget _buildMessagesList() {
    return StreamBuilder<QuerySnapshot>(
      stream: _firestore
          .collection('chat_rooms')
          .doc(widget.chatId)
          .collection('messages')
          .orderBy('createdAt', descending: true)
          .limit(50)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Text('Erreur lors du chargement des messages'),
          );
        }
        
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(
            child: CircularProgressIndicator(),
          );
        }
        
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.chat_bubble_outline,
                  size: 64,
                  color: Colors.grey[400],
                ),
                SizedBox(height: 16),
                Text(
                  'Aucun message',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.grey[600],
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Envoyez le premier message !',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[500],
                  ),
                ),
              ],
            ),
          );
        }
        
        final messages = snapshot.data!.docs;
        
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_scrollController.hasClients) {
            _scrollController.jumpTo(_scrollController.position.minScrollExtent);
          }
        });
        
        // Marquer les messages non lus comme lus
        for (var doc in messages) {
          final data = doc.data() as Map<String, dynamic>;
          if (data['senderId'] == widget.recipientId) {
            final readBy = List<String>.from(data['readBy'] ?? []);
            if (!readBy.contains(_currentUserId)) {
              doc.reference.update({
                'readBy': FieldValue.arrayUnion([_currentUserId]),
              });
            }
          }
        }
        
        return ListView.builder(
          controller: _scrollController,
          reverse: true,
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 20),
          itemCount: messages.length,
          itemBuilder: (context, index) {
            final message = messages[index];
            final data = message.data() as Map<String, dynamic>;
            final senderId = data['senderId'];
            final isMe = senderId == _currentUserId;
            final timestamp = data['createdAt'] as Timestamp?;
            final text = data['messageText'] as String?;
            final imageUrl = data['imageUrl'] as String?;
            
            // Date header
            // Date header
            final bool showDateHeader = index == messages.length - 1 || 
    _shouldShowDateHeader(
      timestamp, 
      index + 1 < messages.length 
          ? (messages[index + 1].data() as Map<String, dynamic>)['createdAt'] as Timestamp?
          : null
    );
            
            return Column(
              children: [
                if (showDateHeader)
                  _buildDateHeader(timestamp),
                _buildMessageBubble(
                  isMe: isMe,
                  text: text ?? '',
                  timestamp: timestamp,
                  imageUrl: imageUrl,
                ),
              ],
            );
          },
        );
      },
    );
  }
  
  bool _shouldShowDateHeader(Timestamp? current, Timestamp? previous) {
  if (current == null || previous == null) return false;
  
  final currentDate = current.toDate();
  final previousDate = previous.toDate();
  
  return currentDate.year != previousDate.year ||
         currentDate.month != previousDate.month ||
         currentDate.day != previousDate.day;
}
  
  Widget _buildDateHeader(Timestamp? timestamp) {
    if (timestamp == null) return SizedBox();
    
    final date = timestamp.toDate();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = DateTime(now.year, now.month, now.day - 1);
    final messageDate = DateTime(date.year, date.month, date.day);
    
    String headerText;
    if (messageDate == today) {
      headerText = 'Aujourd\'hui';
    } else if (messageDate == yesterday) {
      headerText = 'Hier';
    } else {
      headerText = DateFormat('EEEE d MMMM yyyy', 'fr_FR').format(date);
      // Première lettre en majuscule
      headerText = headerText[0].toUpperCase() + headerText.substring(1);
    }
    
    return Container(
      margin: EdgeInsets.symmetric(vertical: 16),
      child: Center(
        child: GlassmorphicContainer(
          blur: 8,
          opacity: 0.1,
          color: Theme.of(context).brightness == Brightness.dark
              ? Colors.white
              : Colors.black,
          borderRadius: 20,
          borderWidth: 0,
          borderColor: Colors.transparent,
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Text(
            headerText,
            style: TextStyle(
              fontSize: 12,
              color: Theme.of(context).brightness == Brightness.dark
                  ? Colors.white.withOpacity(0.8)
                  : Colors.black.withOpacity(0.8),
            ),
          ),
        ),
      ),
    );
  }
  
  Widget _buildMessageBubble({
    required bool isMe,
    required String text,
    required Timestamp? timestamp,
    String? imageUrl,
  }) {
    final maxWidth = MediaQuery.of(context).size.width * 0.7;
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    
    return Container(
      margin: EdgeInsets.only(
        top: 4,
        bottom: 4,
        left: isMe ? 64 : 0,
        right: isMe ? 0 : 64,
      ),
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Column(
        crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          GlassmorphicContainer(
            blur: 10,
            opacity: 0.1,
            color: isMe 
                ? DjayeColors.primary
                : (isDarkMode ? Colors.white : Colors.black),
            borderRadius: 16,
            borderWidth: 0,
            borderColor: Colors.transparent,
            padding: EdgeInsets.symmetric(
              horizontal: imageUrl != null ? 8 : 16,
              vertical: imageUrl != null ? 8 : 12,
            ),
            child: Container(
              constraints: BoxConstraints(maxWidth: maxWidth),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (imageUrl != null) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: GestureDetector(
                        onTap: () {
                          showDialog(
                            context: context,
                            builder: (context) => Dialog(
                              backgroundColor: Colors.transparent,
                              child: CachedNetworkImage(
                                imageUrl: imageUrl,
                                fit: BoxFit.contain,
                                placeholder: (context, url) => Center(
                                  child: CircularProgressIndicator(
                                    color: DjayeColors.secondary,
                                  ),
                                ),
                                errorWidget: (context, url, error) => Icon(
                                  Icons.error,
                                  color: DjayeColors.error,
                                ),
                              ),
                            ),
                          );
                        },
                        child: CachedNetworkImage(
                          imageUrl: imageUrl,
                          fit: BoxFit.cover,
                          width: maxWidth - 16,
                          placeholder: (context, url) => Container(
                            height: 200,
                            width: double.infinity,
                            color: isDarkMode 
                                ? Colors.grey[800] 
                                : Colors.grey[300],
                            child: Center(
                              child: CircularProgressIndicator(
                                color: DjayeColors.secondary,
                              ),
                            ),
                          ),
                          errorWidget: (context, url, error) => Container(
                            height: 200,
                            width: double.infinity,
                            color: isDarkMode 
                                ? Colors.grey[800] 
                                : Colors.grey[300],
                            child: Icon(
                              Icons.error,
                              color: DjayeColors.error,
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (text.isNotEmpty) 
                      SizedBox(height: 8),
                  ],
                  if (text.isNotEmpty)
                    Text(
                      text,
                      style: TextStyle(
                        color: isMe 
                            ? Colors.white 
                            : (isDarkMode ? Colors.white : Colors.black),
                        fontSize: 16,
                      ),
                    ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 4.0, left: 4.0, right: 4.0),
            child: Text(
              _formatTime(timestamp),
              style: TextStyle(
                fontSize: 10,
                color: isDarkMode 
                    ? Colors.grey[400] 
                    : Colors.grey[600],
              ),
            ),
          ),
        ],
      ),
    );
  }
}