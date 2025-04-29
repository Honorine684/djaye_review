import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:djaye/components/glassmorphic_container.dart';
import 'package:djaye/pages/chat/chat_bubble.dart';
import 'package:djaye/providers/theme_constants.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:image_picker/image_picker.dart';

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
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ChatServices _chatServices = ChatServices();
  final FirebaseAuth _firebaseAuth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  bool _isTyping = false;
  bool _showAttachmentOptions = false;
  bool _isSending = false;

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
    if (_messageController.text.isEmpty) return;
    
    setState(() {
      _isSending = true;
    });

    try {
      await _chatServices.sendMessage(
          widget.receiverUserId, _messageController.text);
      _messageController.clear();
      _stopTyping();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur lors de l\'envoi du message')),
      );
    } finally {
      setState(() {
        _isSending = false;
      });
    }
  }

  void _toggleAttachmentOptions() {
    setState(() {
      _showAttachmentOptions = !_showAttachmentOptions;
    });
  }

  Future<void> _sendImage() async {
    try {
      final image = await _chatServices.pickImage(ImageSource.gallery);
      if (image != null) {
        await _chatServices.sendOptimizedImageMessage(widget.receiverUserId, image);
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur lors de l\'envoi de l\'image')),
      );
    } finally {
      _toggleAttachmentOptions();
    }
  }

  Future<void> _takePicture() async {
    try {
      final image = await _chatServices.pickImage(ImageSource.camera);
      if (image != null) {
        await _chatServices.sendOptimizedImageMessage(widget.receiverUserId, image);
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur lors de la prise de photo')),
      );
    } finally {
      _toggleAttachmentOptions();
    }
  }

  void _deleteMessage(String messageId) async {
    try {
      bool confirmDelete = await showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('Supprimer ce message?'),
          content: Text('Cette action est irréversible.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text('Annuler'),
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
        List<String> ids = [_firebaseAuth.currentUser!.uid, widget.receiverUserId];
        ids.sort();
        String chatRoomId = ids.join("_");
        
        await _firestore
            .collection('chat_rooms')
            .doc(chatRoomId)
            .collection('messages')
            .doc(messageId)
            .delete();
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Message supprimé'),
            duration: Duration(seconds: 2),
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
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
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
        extendBodyBehindAppBar: true,
        appBar: AppBar(
          backgroundColor: isDarkMode ? DjayeColors.darkSurface : DjayeColors.primary,
          elevation: 0,
          leadingWidth: 30,
          leading: IconButton(
            icon: Icon(Icons.arrow_back_ios_new_rounded,
                color: Colors.white, size: 20),
            onPressed: () => Navigator.pop(context),
          ),
          title: Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: Colors.white.withOpacity(0.2),
                backgroundImage: widget.receiverPhotoUrl != null
                    ? CachedNetworkImageProvider(widget.receiverPhotoUrl!)
                    : null,
                child: widget.receiverPhotoUrl == null
                    ? Icon(Icons.person, color: Colors.white)
                    : null,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.receiverUserName,
                      style: TextStyle(
                        color: Colors.white, 
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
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
                            color: Colors.white.withOpacity(0.8),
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
              icon: Icon(Icons.video_call_rounded, color: Colors.white),
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Appel vidéo - Fonctionnalité à venir')),
                );
              },
            ),
            IconButton(
              icon: Icon(Icons.phone, color: Colors.white),
              onPressed: () {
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
                      DjayeColors.lightBackground.withOpacity(0.9),
                      DjayeColors.lightBackground,
                    ],
            ),
          ),
          child: Column(
            children: [
              Expanded(
                child: Container(
                  margin: EdgeInsets.only(top: AppBar().preferredSize.height + MediaQuery.of(context).padding.top),
                  child: StreamBuilder<QuerySnapshot>(
                    stream: _chatServices.getMessage(
                      widget.receiverUserId,
                      _firebaseAuth.currentUser!.uid,
                    ),
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return Center(
                          child: Text("Erreur: ${snapshot.error}",
                              style: TextStyle(color: colorScheme.error)),
                        );
                      }

                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return Center(
                          child: CircularProgressIndicator(
                            color: colorScheme.primary),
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
                                color: isDarkMode ? Colors.white.withOpacity(0.5) : Colors.grey[400],
                              ),
                              SizedBox(height: 16),
                              Text(
                                "Aucun message. Commencez la conversation!",
                                style: TextStyle(
                                  color: isDarkMode ? Colors.white.withOpacity(0.7) : Colors.grey[600],
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                        );
                      }

                      return ListView.builder(
                        reverse: true,
                        padding: const EdgeInsets.all(16),
                        itemCount: snapshot.data!.docs.length,
                        itemBuilder: (context, index) {
                          final document = snapshot.data!.docs[index];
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
                GlassmorphicContainer(
                  blur: 10,
                  opacity: isDarkMode ? 0.2 : 0.1,
                  color: isDarkMode ? Colors.black : Colors.white,
                  borderRadius: 0,
                  borderWidth: 0,
                  borderColor: Colors.transparent,
                  padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 15),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildAttachmentOption(
                        Icons.image,
                        DjayeColors.success,
                        'Galerie',
                        _sendImage,
                      ),
                      _buildAttachmentOption(
                        Icons.camera_alt,
                        DjayeColors.primary,
                        'Caméra',
                        _takePicture,
                      ),
                      _buildAttachmentOption(
                        Icons.location_on,
                        DjayeColors.secondary,
                        'Position',
                        () {
                          _toggleAttachmentOptions();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Partage de position - Fonctionnalité à venir')),
                          );
                        },
                      ),
                      _buildAttachmentOption(
                        Icons.contact_page,
                        DjayeColors.tertiary,
                        'Contact',
                        () {
                          _toggleAttachmentOptions();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Partage de contact - Fonctionnalité à venir')),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              GlassmorphicContainer(
                blur: 10,
                opacity: isDarkMode ? 0.2 : 0.1,
                color: isDarkMode ? Colors.black : Colors.white,
                borderRadius: 0,
                borderWidth: 0,
                borderColor: Colors.transparent,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                child: Row(
                  children: [
                    IconButton(
                      icon: Icon(
                        _showAttachmentOptions ? Icons.close : Icons.add_circle_outline,
                        color: DjayeColors.secondary,
                      ),
                      onPressed: _toggleAttachmentOptions,
                    ),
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
                              borderRadius: BorderRadius.circular(24),
                              borderSide: BorderSide.none,
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      width: 45,
                      height: 45,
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
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            : Icon(Icons.send, color: Colors.white, size: 20),
                        onPressed: _isSending ? null : _sendMessage,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAttachmentOption(
    IconData icon,
    Color color,
    String label,
    VoidCallback onTap,
  ) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: color.withOpacity(0.9),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: color.withOpacity(0.3),
                  blurRadius: 8,
                  spreadRadius: 0,
                ),
              ],
            ),
            child: Icon(icon, color: Colors.white),
          ),
          const SizedBox(height: 5),
          Text(
            label, 
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: isDarkMode ? Colors.white : Colors.black87,
            )
          ),
        ],
      ),
    );
  }
}