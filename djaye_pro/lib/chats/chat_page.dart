import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:djaye_pro/chats/chat_bubble.dart';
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
          title: const Text('Supprimer ce message?'),
          content: const Text('Cette action est irréversible.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Annuler'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text(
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
          const SnackBar(
            content: Text('Message supprimé'),
            duration: Duration(seconds: 2),
            backgroundColor: Colors.green,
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
                color: Colors.black, size: 20),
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
                      style: const TextStyle(color: Colors.black, fontSize: 16),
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
                            color: Colors.black.withOpacity(0.8),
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
              icon: const Icon(Icons.video_call_rounded, color: Colors.white),
              onPressed: () {
                // Fonctionnalité d'appel vidéo
              },
            ),
            IconButton(
              icon: const Icon(Icons.phone, color: Colors.white),
              onPressed: () {
                // Fonctionnalité d'appel audio
              },
            ),
          ],
          backgroundColor: Colors.white,
        ),
        body: Column(
          children: [
            Expanded(
              child: Container(
                decoration: const BoxDecoration(
                  color: Color(0xFFF5F5F5),
                ),
                child: StreamBuilder<QuerySnapshot>(
                  stream: _chatServices.getMessage(
                    widget.receiverUserId,
                    _firebaseAuth.currentUser!.uid,
                  ),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Text("Erreur: ${snapshot.error}");
                    }

                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                      return const Center(
                        child: Text(
                          "Aucun message. Commencez la conversation!",
                          style: TextStyle(color: Colors.grey),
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
                color: Colors.white,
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
              color: Colors.white,
              child: Row(
                children: [
                  IconButton(
                    icon: Icon(
                        _showAttachmentOptions ? Icons.close : Icons.attach_file,
                        color: Colors.grey),
                    onPressed: _toggleAttachmentOptions,
                  ),
                  Expanded(
                    child: TextField(
                      cursorColor: Colors.grey,
                      controller: _messageController,
                      onChanged: (text) {
                        if (text.isNotEmpty) {
                          _startTyping();
                        } else {
                          _stopTyping();
                        }
                      },
                      decoration: InputDecoration(
                        hintText: "Écrire un message...",
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(20),
                          borderSide: BorderSide.none,
                        ),
                        filled: true,
                        fillColor: Colors.grey[200],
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
          Text(label, style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
  }
}