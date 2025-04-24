import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:djaye_plus/chats/bubble_chat.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';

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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final primaryColor = Color(0xFF296e48); // Conserver la couleur d'accent de l'app
    
    return Scaffold(
      appBar: AppBar(
        leadingWidth: 30,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded,
              color: colorScheme.onSurface, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(
          children: [
            CircleAvatar(
              radius: 20,
              backgroundImage: widget.receiverPhotoUrl != null
                  ? NetworkImage(widget.receiverPhotoUrl!)
                  : const AssetImage('assets/default_avatar.png')
                      as ImageProvider,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.receiverUserFirstname,
                    style: TextStyle(color: colorScheme.onSurface, fontSize: 16),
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
                          color: colorScheme.onSurface.withOpacity(0.8),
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
        backgroundColor: theme.appBarTheme.backgroundColor,
      ),
      body: Column(
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: theme.brightness == Brightness.dark 
                    ? colorScheme.surface.withOpacity(0.7)
                    : Color(0xFFF5F5F5),
              ),
              child: StreamBuilder<QuerySnapshot>(
                stream: _chatServices.getMessage(
                  widget.receiverUserId,
                  _firebaseAuth.currentUser!.uid,
                ),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Text(
                      "Erreur: ${snapshot.error}",
                      style: TextStyle(color: colorScheme.error),
                    );
                  }

                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return Center(child: CircularProgressIndicator(color: primaryColor));
                  }

                  if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                    return Center(
                      child: Text(
                        "Aucun message. Commencez la conversation!",
                        style: TextStyle(color: colorScheme.onSurfaceVariant),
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
              color: theme.brightness == Brightness.dark 
                  ? colorScheme.surfaceVariant
                  : Colors.white,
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
            color: theme.brightness == Brightness.dark 
                ? colorScheme.surfaceVariant
                : Colors.white,
            child: Row(
              children: [
                IconButton(
                  icon: Icon(
                      _showAttachmentOptions ? Icons.close : Icons.attach_file,
                      color: colorScheme.onSurfaceVariant),
                  onPressed: _toggleAttachmentOptions,
                ),
                Expanded(
                  child: TextField(
                    cursorColor: colorScheme.secondary,
                    controller: _messageController,
                    style: TextStyle(color: colorScheme.onSurface),
                    onChanged: (text) {
                      if (text.isNotEmpty) {
                        _startTyping();
                      } else {
                        _stopTyping();
                      }
                    },
                    decoration: InputDecoration(
                      hintText: "Écrire un message...",
                      hintStyle: TextStyle(color: colorScheme.onSurfaceVariant.withOpacity(0.7)),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(20),
                        borderSide: BorderSide.none,
                      ),
                      filled: true,
                      fillColor: theme.inputDecorationTheme.fillColor ?? 
                        (theme.brightness == Brightness.dark 
                          ? colorScheme.surfaceVariant.withOpacity(0.3)
                          : Colors.grey[200]),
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
                  backgroundColor: primaryColor,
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
    );
  }

  Widget _buildAttachmentOption(
      IconData icon, Color color, String label, VoidCallback onTap) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    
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
          Text(label, style: TextStyle(
            fontSize: 12,
            color: colorScheme.onSurface
          )),
        ],
      ),
    );
  }
}