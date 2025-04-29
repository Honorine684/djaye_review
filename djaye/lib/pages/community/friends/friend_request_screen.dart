import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';
import 'package:timeago/timeago.dart' as timeago;
import 'package:djaye/components/glassmorphic_container.dart';

class FriendRequestScreen extends StatefulWidget {
  const FriendRequestScreen({Key? key}) : super(key: key);

  @override
  _FriendRequestScreenState createState() => _FriendRequestScreenState();
}

class _FriendRequestScreenState extends State<FriendRequestScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  String _currentUserId = '';

  List<Map<String, dynamic>> _receivedRequests = [];
  List<Map<String, dynamic>> _sentRequests = [];

  bool _isLoadingReceived = true;
  bool _isLoadingSent = true;
  bool _showReceived = true;

  @override
  void initState() {
    super.initState();
    _getCurrentUserId();
    timeago.setLocaleMessages('fr', timeago.FrMessages());
  }

  Future<void> _getCurrentUserId() async {
    final currentUser = Auth().currentUser;
    if (currentUser != null) {
      setState(() {
        _currentUserId = currentUser.uid;
      });

      _loadReceivedRequests();
      _loadSentRequests();
    }
  }

  Future<void> _loadReceivedRequests() async {
    setState(() {
      _isLoadingReceived = true;
    });

    try {
      final querySnapshot = await _firestore
          .collection('friendships')
          .where('recipientId', isEqualTo: _currentUserId)
          .where('status', isEqualTo: 'pending')
          .orderBy('timestamp', descending: true)
          .get();

      List<Map<String, dynamic>> requests = [];

      for (var doc in querySnapshot.docs) {
        final data = doc.data();
        final senderId = data['senderId'];

        final senderDoc =
            await _firestore.collection('users').doc(senderId).get();

        if (senderDoc.exists) {
          final senderData = senderDoc.data()!;

          requests.add({
            'id': doc.id,
            'userId': senderId,
            'name': senderData['pseudo'] ??
                '${senderData['prenom']} ${senderData['nom']}',
            'photo': senderData['photo'] ?? '',
            'timestamp': data['timestamp'],
          });
        }
      }

      setState(() {
        _receivedRequests = requests;
        _isLoadingReceived = false;
      });
    } catch (e) {
      print('Erreur lors du chargement des demandes reçues: $e');
      setState(() {
        _isLoadingReceived = false;
      });
    }
  }

  Future<void> _loadSentRequests() async {
    setState(() {
      _isLoadingSent = true;
    });

    try {
      final querySnapshot = await _firestore
          .collection('friendships')
          .where('senderId', isEqualTo: _currentUserId)
          .where('status', isEqualTo: 'pending')
          .orderBy('timestamp', descending: true)
          .get();

      List<Map<String, dynamic>> requests = [];

      for (var doc in querySnapshot.docs) {
        final data = doc.data();
        final recipientId = data['recipientId'];

        final recipientDoc =
            await _firestore.collection('users').doc(recipientId).get();

        if (recipientDoc.exists) {
          final recipientData = recipientDoc.data()!;

          requests.add({
            'id': doc.id,
            'userId': recipientId,
            'name': recipientData['pseudo'] ??
                '${recipientData['prenom']} ${recipientData['nom']}',
            'photo': recipientData['photo'] ?? '',
            'timestamp': data['timestamp'],
          });
        }
      }

      setState(() {
        _sentRequests = requests;
        _isLoadingSent = false;
      });
    } catch (e) {
      print('Erreur lors du chargement des demandes envoyées: $e');
      setState(() {
        _isLoadingSent = false;
      });
    }
  }

  Future<void> _acceptRequest(String requestId) async {
    try {
      await _firestore.collection('friendships').doc(requestId).update({
        'status': 'accepted',
        'acceptedAt': FieldValue.serverTimestamp(),
      });

      _loadReceivedRequests();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Demande d\'ami acceptée'),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      print('Erreur lors de l\'acceptation de la demande: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Une erreur est survenue'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _rejectRequest(String requestId) async {
    try {
      await _firestore.collection('friendships').doc(requestId).delete();

      _loadReceivedRequests();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Demande d\'ami rejetée'),
          backgroundColor: Colors.grey[700],
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      print('Erreur lors du rejet de la demande: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Une erreur est survenue'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _cancelRequest(String requestId) async {
    try {
      await _firestore.collection('friendships').doc(requestId).delete();

      _loadSentRequests();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Demande d\'ami annulée'),
          backgroundColor: Colors.grey[700],
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      print('Erreur lors de l\'annulation de la demande: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Une erreur est survenue'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  String _formatTimestamp(Timestamp? timestamp) {
    if (timestamp == null) return '';

    final dateTime = timestamp.toDate();
    return timeago.format(dateTime, locale: 'fr');
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: isDarkMode ? Color(0xFF18191D) : Color(0xFFFAFAFA),
      appBar: AppBar(
        title: Text(
          'Demandes d\'amis',
          style: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 18,
          ),
        ),
        backgroundColor: isDarkMode ? Color(0xFF212428) : Colors.white,
        foregroundColor: isDarkMode ? Colors.white : Colors.black87,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        /* actions: [
          IconButton(
            icon: Icon(Icons.settings),
            onPressed: () {},
          ),
        ], */
      ),
      body: Column(
        children: [
          _buildTabSelector(colorScheme, isDarkMode),
          Expanded(
            child: _showReceived
                ? _buildReceivedRequestsTab(isDarkMode, colorScheme)
                : _buildSentRequestsTab(isDarkMode, colorScheme),
          ),
        ],
      ),
    );
  }

  Widget _buildTabSelector(ColorScheme colorScheme, bool isDarkMode) {
    return Container(
      decoration: BoxDecoration(
        color: isDarkMode ? Color(0xFF212121) : Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 5,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: GlassmorphicContainer(
          borderRadius: 30,
          blur: 5,
          opacity: 0.1,
          borderWidth: 0,
          color:
              isDarkMode ? Colors.white.withOpacity(0.05) : Color(0xFFF5F5F5),
          child: Container(
            padding: EdgeInsets.all(4),
            child: Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () {
                      setState(() {
                        _showReceived = true;
                      });
                    },
                    borderRadius: BorderRadius.circular(26),
                    child: AnimatedContainer(
                      duration: Duration(milliseconds: 250),
                      padding: EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: _showReceived
                            ? (isDarkMode
                                ? Color(0xFF343A40)
                                : Color(0xFFF4D0E3))
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(26),
                      ),
                      child: Text(
                        'Reçue(s)',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontWeight: _showReceived
                              ? FontWeight.bold
                              : FontWeight.normal,
                          fontSize: 15,
                          color: _showReceived
                              ? (isDarkMode ? Colors.white : Color(0xFFE94D97))
                              : (isDarkMode ? Colors.grey : Colors.grey[600]),
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: InkWell(
                    onTap: () {
                      setState(() {
                        _showReceived = false;
                      });
                    },
                    borderRadius: BorderRadius.circular(26),
                    child: AnimatedContainer(
                      duration: Duration(milliseconds: 250),
                      padding: EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: !_showReceived
                            ? (isDarkMode
                                ? Color(0xFF343A40)
                                : Color(0xFFF4D0E3))
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(26),
                      ),
                      child: Text(
                        'Envoyée(s)',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontWeight: !_showReceived
                              ? FontWeight.bold
                              : FontWeight.normal,
                          fontSize: 15,
                          color: !_showReceived
                              ? (isDarkMode ? Colors.white : Color(0xFFE94D97))
                              : (isDarkMode ? Colors.grey : Colors.grey[600]),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildReceivedRequestsTab(bool isDarkMode, ColorScheme colorScheme) {
    if (_isLoadingReceived) {
      return Center(
        child: CircularProgressIndicator(
          color: colorScheme.primary,
        ),
      );
    }

    if (_receivedRequests.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.person_add_disabled,
              size: 64,
              color: isDarkMode ? Colors.grey[600] : Colors.grey[400],
            ),
            SizedBox(height: 16),
            Text(
              'Aucune demande d\'ami reçue',
              style: TextStyle(
                fontSize: 16,
                color: isDarkMode ? Colors.grey[400] : Colors.grey[600],
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadReceivedRequests,
      color: colorScheme.primary,
      child: ListView.builder(
        padding: EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        itemCount: _receivedRequests.length,
        itemBuilder: (context, index) {
          final request = _receivedRequests[index];
          return _buildReceivedRequestCard(request, isDarkMode);
        },
      ),
    );
  }

  Widget _buildSentRequestsTab(bool isDarkMode, ColorScheme colorScheme) {
    if (_isLoadingSent) {
      return Center(
        child: CircularProgressIndicator(
          color: colorScheme.primary,
        ),
      );
    }

    if (_sentRequests.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.hourglass_empty,
              size: 64,
              color: isDarkMode ? Colors.grey[600] : Colors.grey[400],
            ),
            SizedBox(height: 16),
            Text(
              'Aucune demande d\'ami envoyée',
              style: TextStyle(
                fontSize: 16,
                color: isDarkMode ? Colors.grey[400] : Colors.grey[600],
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadSentRequests,
      color: colorScheme.primary,
      child: ListView.builder(
        padding: EdgeInsets.symmetric(vertical: 12),
        itemCount: _sentRequests.length,
        itemBuilder: (context, index) {
          final request = _sentRequests[index];
          return _buildSentRequestCard(request, isDarkMode);
        },
      ),
    );
  }

  Widget _buildReceivedRequestCard(
      Map<String, dynamic> request, bool isDarkMode) {
    return Container(
      margin: EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: isDarkMode ? Color(0xFF262A30) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDarkMode ? Colors.black12 : Colors.grey.withOpacity(0.1),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          children: [
            // Photo de profil
            Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: isDarkMode ? Colors.black12 : Colors.white,
                  width: 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 5,
                    spreadRadius: 0,
                  ),
                ],
              ),
              child: CircleAvatar(
                radius: 24,
                backgroundColor: Color(0xFFE94D97).withOpacity(0.1),
                backgroundImage: request['photo'].isNotEmpty
                    ? CachedNetworkImageProvider(request['photo'])
                    : null,
                child: request['photo'].isEmpty
                    ? Icon(
                        Icons.person,
                        size: 24,
                        color: Color(0xFFE94D97),
                      )
                    : null,
              ),
            ),
            SizedBox(width: 16),

            // Informations
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    request['name'] ?? 'Utilisateur',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: isDarkMode ? Colors.white : Colors.black87,
                    ),
                  ),
                  Row(
                    children: [
                      Icon(
                        Icons.access_time,
                        size: 10,
                        color: isDarkMode ? Colors.grey[400] : Colors.grey[600],
                      ),
                      SizedBox(width: 4),
                      Text(
                        _formatTimestamp(request['timestamp']),
                        style: TextStyle(
                          fontSize: 8,
                          color:
                              isDarkMode ? Colors.grey[400] : Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Bouton rejeter
            Container(
              decoration: BoxDecoration(
                color: isDarkMode ? Color(0xFF3A3F45) : Color(0xFFF2F2F2),
                shape: BoxShape.circle,
              ),
              child: IconButton(
                onPressed: () => _rejectRequest(request['id']),
                icon: Icon(Icons.close),
                iconSize: 18,
                color: isDarkMode ? Colors.white70 : Colors.black54,
                padding: EdgeInsets.all(8),
                constraints: BoxConstraints(),
                tooltip: 'Rejeter',
              ),
            ),
            SizedBox(width: 12),

            // Bouton accepter

            Container(
              decoration: BoxDecoration(
                color: Color(0xFFE94D97),
                shape: BoxShape.circle,
              ),
              child: IconButton(
                onPressed: () => _acceptRequest(request['id']),
                icon: Icon(
                  Icons.check,
                  color: Colors.white,
                  size: 22,
                ),
                iconSize: 18,
                color: isDarkMode ? Colors.white70 : Colors.black54,
                padding: EdgeInsets.all(8),
                constraints: BoxConstraints(),
                tooltip: 'Rejeter',
              ),
            ),
           /*  Material(
              color: Color(0xFFE94D97),
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                onTap: () => _acceptRequest(request['id']),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Center(
                    child: Icon(
                      Icons.check,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                ),
              ),
            ), */
          ],
        ),
      ),
    );
  }

  Widget _buildSentRequestCard(Map<String, dynamic> request, bool isDarkMode) {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: isDarkMode ? Color(0xFF262A30) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDarkMode ? Colors.black12 : Colors.grey.withOpacity(0.1),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 5,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        leading: Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: isDarkMode ? Colors.black12 : Colors.white,
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 4,
                spreadRadius: 0,
              ),
            ],
          ),
          child: CircleAvatar(
            radius: 20,
            backgroundColor: Color(0xFFE94D97).withOpacity(0.1),
            backgroundImage: request['photo'].isNotEmpty
                ? CachedNetworkImageProvider(request['photo'])
                : null,
            child: request['photo'].isEmpty
                ? Icon(
                    Icons.person,
                    size: 20,
                    color: Color(0xFFE94D97),
                  )
                : null,
          ),
        ),
        title: Text(
          request['name'] ?? 'Utilisateur',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w500,
            color: isDarkMode ? Colors.white : Colors.black87,
          ),
        ),
        subtitle: Container(
          margin: EdgeInsets.only(top: 4),
          child: Row(
            children: [
              Container(
                padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.amber.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.schedule,
                      size: 10,
                      color: Colors.amber[700],
                    ),
                    SizedBox(width: 4),
                    Text(
                      'En attente',
                      style: TextStyle(
                        color: Colors.amber[700],
                        fontSize: 8,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                ' · ${_formatTimestamp(request['timestamp'])}',
                style: TextStyle(
                    fontSize: 10,
                    color: isDarkMode ? Colors.grey[400] : Colors.grey[600],
                    overflow: TextOverflow.ellipsis),
              ),
            ],
          ),
        ),
        trailing: Container(
          decoration: BoxDecoration(
            color: isDarkMode ? Color(0xFF3A3F45) : Color(0xFFF2F2F2),
            shape: BoxShape.circle,
          ),
          child: IconButton(
            icon: Icon(Icons.close),
            iconSize: 18,
            color: isDarkMode ? Colors.white70 : Colors.black54,
            onPressed: () => _cancelRequest(request['id']),
            tooltip: 'Annuler',
          ),
        ),
      ),
    );
  }
}
