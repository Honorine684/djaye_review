import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';

class NotificationBadge extends StatefulWidget {
  final Widget child;
  final double size;
  final Color? badgeColor;

  const NotificationBadge({
    Key? key,
    required this.child,
    this.size = 10,
    this.badgeColor,
  }) : super(key: key);

  @override
  State<NotificationBadge> createState() => _NotificationBadgeState();
}

class _NotificationBadgeState extends State<NotificationBadge> {
  Stream<QuerySnapshot>? _notificationsStream;

  @override
  void initState() {
    super.initState();
    _initNotificationsStream();
  }

  void _initNotificationsStream() {
    final authService = Provider.of<Auth>(context, listen: false);
    final userId = authService.getCurrentUser()?.uid;

    if (userId!.isNotEmpty) {
      _notificationsStream = FirebaseFirestore.instance
          .collection('notifications')
          .where('idUser', isEqualTo: userId)
          .where('read', isEqualTo: false)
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
        
        final hasUnreadNotifications = 
            snapshot.hasData && snapshot.data!.docs.isNotEmpty;

        return Stack(
          children: [
            widget.child,
            if (hasUnreadNotifications)
              Positioned(
                right: 0,
                top: 0,
                child: Container(
                  width: widget.size,
                  height: widget.size,
                  decoration: BoxDecoration(
                    color: widget.badgeColor ?? Colors.red,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white,
                      width: 1.5,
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

class NotificationCountBadge extends StatefulWidget {
  final Widget child;
  final double size;
  final Color? badgeColor;
  final Color? textColor;
  final double fontSize;

  const NotificationCountBadge({
    Key? key,
    required this.child,
    this.size = 16,
    this.badgeColor,
    this.textColor,
    this.fontSize = 10,
  }) : super(key: key);

  @override
  State<NotificationCountBadge> createState() => _NotificationCountBadgeState();
}

class _NotificationCountBadgeState extends State<NotificationCountBadge> {
  Stream<QuerySnapshot>? _notificationsStream;

  @override
  void initState() {
    super.initState();
    _initNotificationsStream();
  }

  void _initNotificationsStream() {
    final authService = Provider.of<Auth>(context, listen: false);
    final userId = authService.getCurrentUser()?.uid;

    if (userId!.isNotEmpty) {
      _notificationsStream = FirebaseFirestore.instance
          .collection('notifications')
          .where('idUser', isEqualTo: userId)
          .where('read', isEqualTo: false)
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
                right: 0,
                top: 0,
                child: Container(
                  width: widget.size,
                  height: widget.size,
                  decoration: BoxDecoration(
                    color: widget.badgeColor ?? Colors.red,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white,
                      width: 1.5,
                    ),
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
