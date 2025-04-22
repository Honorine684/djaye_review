import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:djaye_pro/chats/chat_bubble.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';
import 'package:provider/provider.dart';
import 'package:djaye_pro/providers/theme_provider.dart';

class ChatScreen extends StatefulWidget {
  final String receiverUserId;
  final String receiverUserFirstname;
  final String? receiverPhotoUrl;
  final bool isOnline;

  const ChatScreen({
    super.key,
    required this.receiverUserId,
    required this.receiverUserFirstname,
    this.receiverPhotoUrl,
    this.isOnline = false,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ChatServices _chatServices = ChatServices();
  final FirebaseAuth _firebaseAuth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  bool _isTyping = false;
  bool _showAttachmentOptions = false;

  void _startTyping() {
    if (!_isTyping) {
      setState(() => _isTyping = true);
      _chatServices.setTypingStatus(widget.receiverUserId, true);
    }
  }

  void _stopTyping() {
    if (_isTyping) {
      setState(() => _isTyping = false);
      _chatServices.setTypingStatus(widget.receiverUserId, false);
    }
  }

  void _sendMessage() async {
    if (_messageController.text.isNotEmpty) {
      await _chatServices.sendMessage(
          widget.receiverUserId, _messageController.text);
      _messageController.clear();
      _stopTyping();
    }
  }

  void _toggleAttachmentOptions() {
    setState(() {
      _showAttachmentOptions = !_showAttachmentOptions;
    });
  }

  void _sendImage() async {
    _toggleAttachmentOptions();
  }

  void _sendDocument() async {
    _toggleAttachmentOptions();
  }

  void _deleteMessage(String messageId) async {
    try {
      bool confirmDelete = await showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('Supprimer ce message?', style: TextStyle(color: Theme.of(context).colorScheme.onSurface)),
          content: Text('Cette action est irréversible.', style: TextStyle(color: Theme.of(context).colorScheme.onSurface)),
          backgroundColor: Theme.of(context).colorScheme.surface,
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text('Annuler', style: TextStyle(color: Theme.of(context).colorScheme.primary)),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(
                'Supprimer',
                style: TextStyle(color: Colors.red),
              ),
            ),
          ],
        ),
      ) ?? false;

      if (confirmDelete) {
        await _firestore.collection('messages').doc(messageId).delete();
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Message supprimé'),
            duration: Duration(seconds: 2),
            backgroundColor: Theme.of(context).colorScheme.primary,
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur: Impossible de supprimer le message'),
          backgroundColor: Colors.red,
        ),
      );
      print('Erreur lors de la suppression: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDarkMode = themeProvider.isDarkMode;
    final colorScheme = Theme.of(context).colorScheme;

    return GestureDetector(
      onTap: () {
        FocusScope.of(context).unfocus();
        if (_showAttachmentOptions) {
          setState(() {
            _showAttachmentOptions = false;
          });
        }
      },
      child: Scaffold(
        appBar: AppBar(
          leadingWidth: 30,
          leading: IconButton(
            icon: Icon(Icons.arrow_back_ios_new_rounded,
                color: isDarkMode ? Colors.white : Colors.black, size: 20),
            onPressed: () => Navigator.pop(context),
          ),
          title: Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundImage: widget.receiverPhotoUrl != null
                    ? NetworkImage(widget.receiverPhotoUrl!)
                    : AssetImage('assets/default_avatar.png')
                        as ImageProvider,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.receiverUserFirstname,
                      style: TextStyle(
                        color: isDarkMode ? Colors.white : Colors.black, 
                        fontSize: 16
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    StreamBuilder<DocumentSnapshot>(
                      stream: _chatServices
                          .getUserTypingStatus(widget.receiverUserId),
                      builder: (context, snapshot) {
                        final bool isReceiverTyping =
                            snapshot.hasData && snapshot.data!.exists
                                ? (snapshot.data!.data()
                                        as Map<String, dynamic>)['isTyping'] ??
                                    false
                                : false;

                        return Text(
                          isReceiverTyping
                              ? 'En train d\'écrire...'
                              : widget.isOnline
                                  ? 'En ligne'
                                  : 'Hors ligne',
                          style: TextStyle(
                            color: isDarkMode ? Colors.white70 : Colors.black.withOpacity(0.8),
                            fontSize: 12,
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            IconButton(
              icon: Icon(Icons.video_call_rounded, 
                  color: isDarkMode ? Colors.white : colorScheme.primary),
              onPressed: () {
                // Fonctionnalité d'appel vidéo
              },
            ),
            IconButton(
              icon: Icon(Icons.phone, 
                  color: isDarkMode ? Colors.white : colorScheme.primary),
              onPressed: () {
                // Fonctionnalité d'appel audio
              },
            ),
          ],
          backgroundColor: isDarkMode ? colorScheme.surface : Colors.white,
          elevation: 1,
        ),
        body: Column(
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: isDarkMode ? colorScheme.background : Color(0xFFF5F5F5),
                ),
                child: StreamBuilder<QuerySnapshot>(
                  stream: _chatServices.getMessage(
                    widget.receiverUserId,
                    _firebaseAuth.currentUser!.uid,
                  ),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Text("Erreur: ${snapshot.error}",
                          style: TextStyle(color: colorScheme.error));
                    }

                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return Center(
                          child: CircularProgressIndicator(
                              color: colorScheme.primary));
                    }

                    if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                      return Center(
                        child: Text(
                          "Aucun message. Commencez la conversation!",
                          style: TextStyle(color: colorScheme.onSurface.withOpacity(0.6)),
                        ),
                      );
                    }

                    return ListView.builder(
                      reverse: false,
                      padding: const EdgeInsets.all(10),
                      itemCount: snapshot.data!.docs.length,
                      itemBuilder: (context, index) {
                        final document = snapshot
                            .data!.docs[snapshot.data!.docs.length - 1 - index];
                        return ChatBubble(
                          document: document,
                          onReact: (emoji) => _chatServices.addReaction(
                              document.id, widget.receiverUserId, emoji),
                          onDelete: () => _deleteMessage(document.id),
                        );
                      },
                    );
                  },
                ),
              ),
            ),
            if (_showAttachmentOptions)
              Container(
                padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 15),
                color: isDarkMode ? colorScheme.surface : Colors.white,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildAttachmentOption(
                        Icons.image, Colors.green, 'Image', _sendImage),
                    _buildAttachmentOption(
                        Icons.camera_alt, Colors.blue, 'Camera', () {}),
                    _buildAttachmentOption(Icons.insert_drive_file, Colors.orange,
                        'Document', _sendDocument),
                    _buildAttachmentOption(
                        Icons.location_on, Colors.red, 'Location', () {}),
                  ],
                ),
              ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
              color: isDarkMode ? colorScheme.surface : Colors.white,
              child: Row(
                children: [
                  IconButton(
                    icon: Icon(
                        _showAttachmentOptions ? Icons.close : Icons.attach_file,
                        color: isDarkMode ? Colors.white70 : Colors.grey),
                    onPressed: _toggleAttachmentOptions,
                  ),
                  Expanded(
                    child: TextField(
                      cursorColor: isDarkMode ? Colors.white70 : Colors.grey,
                      controller: _messageController,
                      onChanged: (text) {
                        if (text.isNotEmpty) {
                          _startTyping();
                        } else {
                          _stopTyping();
                        }
                      },
                      style: TextStyle(
                        color: isDarkMode ? Colors.white : Colors.black,
                      ),
                      decoration: InputDecoration(
                        hintText: "Écrire un message...",
                        hintStyle: TextStyle(
                          color: isDarkMode ? Colors.white54 : Colors.grey[600],
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(20),
                          borderSide: BorderSide.none,
                        ),
                        filled: true,
                        fillColor: isDarkMode 
                            ? colorScheme.surfaceContainerHighest 
                            : Colors.grey[200],
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 15,
                          vertical: 10,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: Color(0xFF296e48),
                    child: IconButton(
                      icon: const Icon(Icons.send, color: Colors.white, size: 20),
                      onPressed: _sendMessage,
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

  Widget _buildAttachmentOption(
      IconData icon, Color color, String label, VoidCallback onTap) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: 25,
            backgroundColor: color,
            child: Icon(icon, color: Colors.white),
          ),
          const SizedBox(height: 5),
          Text(label, 
              style: TextStyle(
                fontSize: 12,
                color: isDarkMode ? Colors.white : Colors.black,
              )),
        ],
      ),
    );
  }
}