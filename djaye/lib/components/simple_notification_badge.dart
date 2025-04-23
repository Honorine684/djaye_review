import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class CustomNotificationBadge extends StatefulWidget {
  final Widget child;
  final double size;
  final Color? badgeColor;
  final Color? textColor;
  final double fontSize;

  const CustomNotificationBadge({
    Key? key,
    required this.child,
    this.size = 16,
    this.badgeColor,
    this.textColor,
    this.fontSize = 10,
  }) : super(key: key);

  @override
  State<CustomNotificationBadge> createState() => _CustomNotificationBadgeState();
}

class _CustomNotificationBadgeState extends State<CustomNotificationBadge> {
  Stream<QuerySnapshot>? _notificationsStream;

  @override
  void initState() {
    super.initState();
    _initNotificationsStream();
  }

  void _initNotificationsStream() {
    final userId = FirebaseAuth.instance.currentUser?.uid;

    if (userId != null) {
      _notificationsStream = FirebaseFirestore.instance
          .collection('notifications')
          .where('receiverId', isEqualTo: userId)
          .where('isRead', isEqualTo: false)
          .snapshots();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_notificationsStream == null) {
      return widget.child;
    }

    return StreamBuilder<QuerySnapshot>(
      stream: _notificationsStream,
      builder: (context, snapshot) {
        final unreadCount = snapshot.hasData ? snapshot.data!.docs.length : 0;
        
        return Stack(
          children: [
            widget.child,
            if (unreadCount > 0)
              Positioned(
                right: 8,
                top: 5,
                child: Container(
                  width: widget.size,
                  height: widget.size,
                  decoration: BoxDecoration(
                    color: widget.badgeColor ?? Colors.red,
                    shape: BoxShape.circle,
                   /*  border: Border.all(
                      color: Colors.white,
                      width: 1.5,
                    ), */
                  ),
                  child: Center(
                    child: Text(
                      unreadCount > 9 ? '9+' : unreadCount.toString(),
                      style: TextStyle(
                        color: widget.textColor ?? Colors.white,
                        fontSize: widget.fontSize,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}