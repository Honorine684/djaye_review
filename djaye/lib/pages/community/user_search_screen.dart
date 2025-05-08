import 'package:djaye/providers/theme_constants.dart';
import 'package:djaye/providers/theme_provider.dart';
import 'package:djaye/services/friendship/friendship_service.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';
import 'package:provider/provider.dart';

class UserSearchScreen extends StatefulWidget {
  const UserSearchScreen({super.key});

  @override
  _UserSearchScreenState createState() => _UserSearchScreenState();
}

class _UserSearchScreenState extends State<UserSearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FriendshipService _friendshipService = FriendshipService();
  String _currentUserId = '';

  List<Map<String, dynamic>> _searchResults = [];
  bool _isLoading = false;
  String? _errorMessage;

  final Map<String, String> _friendshipStatus = {};

  @override
  void initState() {
    super.initState();
    _getCurrentUserId();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _getCurrentUserId() async {
    final currentUser = Auth().currentUser;
    if (currentUser != null) {
      setState(() {
        _currentUserId = currentUser.uid;
      });
    }
  }

  Future<void> _searchUsers(String query) async {
    if (query.length < 3) {
      setState(() {
        _searchResults = [];
        _errorMessage = 'Entrez au moins 3 caractères pour rechercher';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final querySnapshot = await _firestore
          .collection('users')
          .where('role', isEqualTo: 'client')
          .get();

      final queryLower = query.toLowerCase();
      final results = querySnapshot.docs.where((doc) {
        final data = doc.data();

        if (doc.id == _currentUserId) return false;

        final pseudo = (data['pseudo'] ?? '').toLowerCase();
        final prenom = (data['prenom'] ?? '').toLowerCase();
        final nom = (data['nom'] ?? '').toLowerCase();

        return pseudo.contains(queryLower) ||
            prenom.contains(queryLower) ||
            nom.contains(queryLower) ||
            '$prenom $nom'.contains(queryLower);
      }).map((doc) {
        final data = doc.data();
        return {
          'id': doc.id,
          'pseudo': data['pseudo'] ?? 'Utilisateur',
          'prenom': data['prenom'] ?? '',
          'nom': data['nom'] ?? '',
          'photo': data['photo'] ?? '',
        };
      }).toList();

      for (var user in results) {
        final status = await _friendshipService.getFriendshipStatus(user['id']);
        setState(() {
          _friendshipStatus[user['id']] = status;
        });
      }

      setState(() {
        _searchResults = results;
        _isLoading = false;
      });
    } catch (e) {
      print('Erreur lors de la recherche: $e');
      setState(() {
        _searchResults = [];
        _errorMessage = 'Une erreur est survenue lors de la recherche';
        _isLoading = false;
      });
    }
  }

  Future<void> _sendFriendRequest(String userId) async {
    setState(() {
      _friendshipStatus[userId] = 'sending';
    });

    final String? friendshipId =
        await _friendshipService.sendFriendRequest(userId);

    setState(() {
      if (friendshipId != null) {
        _friendshipStatus[userId] = 'sent';
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Demande d\'ami envoyée avec succès'),
          backgroundColor: Colors.green,
        ));
      } else {
        _friendshipStatus[userId] = 'none';
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Échec de l\'envoi de la demande'),
          backgroundColor: Colors.red,
        ));
      }
    });
  }

  Future<void> _cancelFriendRequest(String userId) async {
    try {
      final querySnapshot = await _firestore
          .collection('friendships')
          .where('senderId', isEqualTo: _currentUserId)
          .where('recipientId', isEqualTo: userId)
          .where('status', isEqualTo: 'pending')
          .limit(1)
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        await querySnapshot.docs.first.reference.delete();

        setState(() {
          _friendshipStatus[userId] = 'none';
        });

        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Demande d\'ami annulée')));
      }
    } catch (e) {
      print('Erreur lors de l\'annulation de la demande d\'ami: $e');
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Une erreur est survenue')));
    }
  }

  Future<void> _acceptFriendRequest(String userId) async {
    try {
      final querySnapshot = await _firestore
          .collection('friendships')
          .where('senderId', isEqualTo: userId)
          .where('recipientId', isEqualTo: _currentUserId)
          .where('status', isEqualTo: 'pending')
          .limit(1)
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        final friendshipId = querySnapshot.docs.first.id;
        final success =
            await _friendshipService.acceptFriendRequest(friendshipId);

        if (success) {
          setState(() {
            _friendshipStatus[userId] = 'friends';
          });

          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text('Demande d\'ami acceptée')));
        }
      }
    } catch (e) {
      print('Erreur lors de l\'acceptation de la demande d\'ami: $e');
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Une erreur est survenue')));
    }
  }

  Future<void> _rejectFriendRequest(String userId) async {
    try {
      final querySnapshot = await _firestore
          .collection('friendships')
          .where('senderId', isEqualTo: userId)
          .where('recipientId', isEqualTo: _currentUserId)
          .where('status', isEqualTo: 'pending')
          .limit(1)
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        final friendshipId = querySnapshot.docs.first.id;
        final success =
            await _friendshipService.rejectFriendRequest(friendshipId);

        if (success) {
          setState(() {
            _friendshipStatus[userId] = 'none';
          });

          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text('Demande d\'ami rejetée')));
        }
      }
    } catch (e) {
      print('Erreur lors du rejet de la demande d\'ami: $e');
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Une erreur est survenue')));
    }
  }

  Future<void> _unfriend(String userId) async {
    try {
      final querySnapshot = await _firestore
          .collection('friendships')
          .where('users', arrayContains: _currentUserId)
          .get();

      for (var doc in querySnapshot.docs) {
        final List<String> users = List<String>.from(doc.data()['users']);
        if (users.contains(userId)) {
          await doc.reference.delete();

          setState(() {
            _friendshipStatus[userId] = 'none';
          });

          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text('Contact retiré des amis')));

          break;
        }
      }
    } catch (e) {
      print('Erreur lors de la suppression de l\'ami: $e');
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Une erreur est survenue')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDarkMode = themeProvider.isDarkMode;

    return Scaffold(
      appBar: AppBar(
        title: Text('Rechercher des amis',
            style: TextStyle(
                color:
                    isDarkMode ? DjayeColors.lightText : DjayeColors.darkText)),
        backgroundColor:
            isDarkMode ? DjayeColors.darkSurface : DjayeColors.lightSurface,
        foregroundColor:
            isDarkMode ? DjayeColors.lightText : DjayeColors.darkText,
      ),
      body: Column(
        children: [
          _buildSearchBar(),
          Expanded(
            child: _buildSearchResults(),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDarkMode = themeProvider.isDarkMode;
    return Container(
      padding: EdgeInsets.all(16),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Rechercher par pseudo ou nom...',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                fillColor: Theme.of(context).brightness == Brightness.dark
                    ? Colors.white.withOpacity(0.1)
                    : Colors.grey.withOpacity(0.1),
                contentPadding:
                    EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              ),
              onChanged: (value) {
                if (value.isEmpty) {
                  setState(() {
                    _searchResults = [];
                    _errorMessage = null;
                  });
                }
              },
              onSubmitted: (value) {
                if (value.isNotEmpty) {
                  _searchUsers(value);
                }
              },
            ),
          ),
          SizedBox(width: 8),
          TextButton(
            onPressed: () {
              final query = _searchController.text.trim();
              if (query.isNotEmpty) {
                _searchUsers(query);
              }
            },
            style: TextButton.styleFrom(
              backgroundColor: Theme.of(context).brightness == Brightness.dark
                  ? Colors.white.withOpacity(0.1)
                  : Colors.grey.withOpacity(0.1),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(30),
              ),
              minimumSize: Size(50, 50),
              padding: EdgeInsets.zero,
            ),
            child: Icon(Icons.search)
          )
        ],
      ),
    );
  }

  Widget _buildSearchResults() {
  
  if (_isLoading) {
    return Center(
      child: CircularProgressIndicator(),
    );
  }
  
  
  if (_errorMessage != null) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Text(
          _errorMessage!,
          style: TextStyle(
            color: Colors.red,
            fontStyle: FontStyle.italic,
          ),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
  
  
  if (_searchResults.isEmpty && _searchController.text.isNotEmpty) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Text(
          'Aucun utilisateur trouvé pour "${_searchController.text}"',
          style: TextStyle(
            fontStyle: FontStyle.italic,
            color: Colors.grey[600],
          ),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
  
  
  if (_searchResults.isNotEmpty) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
          child: Text(
            '${_searchResults.length} résultat${_searchResults.length > 1 ? 's' : ''}',
            style: TextStyle(
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        
        
        Expanded(
          child: ListView.builder(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            itemCount: _searchResults.length,
            itemBuilder: (context, index) {
              final user = _searchResults[index];
              return _buildUserCard(user);
            },
          ),
        ),
      ],
    );
  }
  
  
  return Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.search,
          size: 48,
          color: Colors.grey[400],
        ),
        SizedBox(height: 16),
        Text(
          'Recherchez des utilisateurs par pseudo ou nom',
          style: TextStyle(
            color: Colors.grey[600],
            fontSize: 16,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    ),
  );
}

  Widget _buildUserCard(Map<String, dynamic> user) {
    final userId = user['id'];
    final friendStatus = _friendshipStatus[userId] ?? 'none';

    return Card(
      margin: EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      elevation: 2,
      child: ListTile(
        contentPadding: EdgeInsets.all(12),
        leading: CircleAvatar(
          radius: 28,
          backgroundColor:
              Theme.of(context).colorScheme.primary.withOpacity(0.1),
          backgroundImage: user['photo'].isNotEmpty
              ? CachedNetworkImageProvider(user['photo'])
              : null,
          child: user['photo'].isEmpty
              ? Icon(
                  Icons.person,
                  size: 30,
                  color: Theme.of(context).colorScheme.primary,
                )
              : null,
        ),
        title: Text(
          user['pseudo'],
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        subtitle: Text(
          '${user['prenom']} ${user['nom']}'.trim(),
          style: TextStyle(
            color: Colors.grey[600],
          ),
        ),
        trailing: _buildActionButton(userId, friendStatus),
      ),
    );
  }

  Widget _buildActionButton(String userId, String status) {
    switch (status) {
      case 'none':
        return ElevatedButton.icon(
          onPressed: () => _sendFriendRequest(userId),
          icon: Icon(Icons.person_add_alt, size: 16),
          label: Text('Ajouter'),
          style: ElevatedButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.primary,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
          ),
        );

      case 'sending':
        return ElevatedButton.icon(
          onPressed: null,
          icon: SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          ),
          label: Text('Envoi...'),
          style: ElevatedButton.styleFrom(
            backgroundColor:
                Theme.of(context).colorScheme.primary.withOpacity(0.7),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
          ),
        );

      case 'sent':
        return OutlinedButton.icon(
          onPressed: () => _cancelFriendRequest(userId),
          icon: Icon(Icons.hourglass_empty, size: 16),
          label: Text('En attente'),
          style: OutlinedButton.styleFrom(
            foregroundColor: Colors.orange,
            side: BorderSide(color: Colors.orange),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
          ),
        );

      case 'received':
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              onPressed: () => _rejectFriendRequest(userId),
              icon: Icon(Icons.close, color: Colors.red),
              tooltip: 'Rejeter',
            ),
            IconButton(
              onPressed: () => _acceptFriendRequest(userId),
              icon: Icon(Icons.check, color: Colors.green),
              tooltip: 'Accepter',
            ),
          ],
        );

      case 'friends':
        return OutlinedButton.icon(
          onPressed: () => _unfriend(userId),
          icon: Icon(Icons.check, size: 16),
          label: Text('Ami'),
          style: OutlinedButton.styleFrom(
            foregroundColor: Colors.green,
            side: BorderSide(color: Colors.green),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
          ),
        );

      default:
        return Container();
    }
  }
}
