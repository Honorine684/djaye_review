import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class ChatBubble extends StatefulWidget {
  final DocumentSnapshot document;
  final Function(String emoji)? onReact;
  final Function()? onDelete;

  const ChatBubble({
    super.key,
    required this.document,
    this.onReact,
    this.onDelete,
  });

  @override
  State<ChatBubble> createState() => _ChatBubbleState();
}

class _ChatBubbleState extends State<ChatBubble> {
  final FirebaseAuth firebaseAuth = FirebaseAuth.instance;
  bool _showReactions = false;
  bool _showOptions = false; 

  final List<String> _reactions = ['👍', '❤️', '😂', '😮', '😢', '🙏'];

  @override
  Widget build(BuildContext context) {
    Map<String, dynamic> data = widget.document.data()! as Map<String, dynamic>;
    bool isMe = data["senderId"] == firebaseAuth.currentUser!.uid;
    
    List<dynamic> reactions = data['reactions'] ?? [];
    
    String formattedTime = '';
    if (data['createdAt'] != null) {
      try {
        final timestamp = data['createdAt'] as Timestamp;
        final dateTime = timestamp.toDate();
        formattedTime = DateFormat('HH:mm').format(dateTime);
      } catch (e) {
        formattedTime = '00:00';
      }
    }

    void closeReactionsAndOptions() {
      if (_showReactions || _showOptions) {
        setState(() {
          _showReactions = false;
          _showOptions = false;
        });
      }
    }

    Color primaryColor = Theme.of(context).colorScheme.primary;
    Color secondaryColor = Theme.of(context).colorScheme.secondary;

    return GestureDetector(
      onTap: closeReactionsAndOptions,
      behavior: HitTestBehavior.translucent,
      child: Align(
        alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.75,
          ),
          margin: const EdgeInsets.symmetric(vertical: 5),
          child: Column(
            crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
            children: [
              GestureDetector(
                onLongPress: () {
                  setState(() {
                    _showOptions = false;
                    _showReactions = !_showReactions;
                  });
                },
                onTap: () {
                  if (isMe) {
                    setState(() {
                      _showReactions = false;
                      _showOptions = !_showOptions;
                    });
                  }
                },
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: isMe 
                              ? [primaryColor, primaryColor.withOpacity(0.8)]
                              : [Colors.white, Colors.white.withOpacity(0.9)],
                        ),
                        borderRadius: BorderRadius.only(
                          topLeft: const Radius.circular(18),
                          topRight: const Radius.circular(18),
                          bottomLeft: isMe ? const Radius.circular(18) : Radius.zero,
                          bottomRight: isMe ? Radius.zero : const Radius.circular(18),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: isMe 
                                ? primaryColor.withOpacity(0.3)
                                : Colors.grey.withOpacity(0.2),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          )
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            data["messageText"],
                            style: TextStyle(
                              color: isMe ? Colors.white : Colors.black87,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Text(
                                formattedTime,
                                style: TextStyle(
                                  color: isMe 
                                      ? Colors.white.withOpacity(0.7) 
                                      : Colors.black54,
                                  fontSize: 10,
                                ),
                              ),
                              const SizedBox(width: 4),
                              if (isMe)
                                Icon(
                                  data["readBy"]?.length > 1 
                                      ? Icons.done_all 
                                      : Icons.done,
                                  size: 14,
                                  color: Colors.white.withOpacity(0.7),
                                )
                            ],
                          ),
                        ],
                      ),
                    ),
                    
                    if (reactions.isNotEmpty)
                      Positioned(
                        bottom: -10,
                        right: isMe ? null : 5,
                        left: isMe ? 5 : null,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.1),
                                blurRadius: 3,
                                offset: const Offset(0, 1),
                              )
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: reactions.map((reaction) {
                              return Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 2),
                                child: Text(
                                  reaction['emoji'] as String,
                                  style: const TextStyle(fontSize: 12),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              
              if (_showReactions)
                Container(
                  margin: const EdgeInsets.only(top: 5),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 5,
                        offset: const Offset(0, 1),
                      )
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: _reactions.map((emoji) {
                      return GestureDetector(
                        onTap: () {
                          if (widget.onReact != null) {
                            widget.onReact!(emoji);
                          }
                          setState(() {
                            _showReactions = false;
                          });
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 5),
                          child: Text(
                            emoji,
                            style: const TextStyle(fontSize: 20),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              
              if (_showOptions && isMe)
                Container(
                  margin: const EdgeInsets.only(top: 5),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(15),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 5,
                        offset: const Offset(0, 1),
                      )
                    ],
                  ),
                  child: GestureDetector(
                    onTap: () {
                      if (widget.onDelete != null) {
                        widget.onDelete!();
                      }
                      setState(() {
                        _showOptions = false;
                      });
                    },
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.delete, color: Colors.red, size: 18),
                        SizedBox(width: 5),
                        Text(
                          "Supprimer",
                          style: TextStyle(
                            color: Colors.red,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}