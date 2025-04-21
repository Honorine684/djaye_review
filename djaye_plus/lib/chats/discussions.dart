import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:djaye_plus/chats/chat_page.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:icons_plus/icons_plus.dart';
import 'package:intl/intl.dart';


class DiscussionsList extends StatefulWidget {
  const DiscussionsList({super.key});

  @override
  State<DiscussionsList> createState() => _DiscussionsListState();
}

class _DiscussionsListState extends State<DiscussionsList> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Messages',
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 2,
        /* actions: [
          IconButton(
            icon: const Icon(Icons.group_add, color: Colors.white),
            onPressed: () {
            },
          ),
        ], */
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              cursorColor: Colors.grey,
              controller: _searchController,
              onChanged: (value) {
                setState(() {
                  _searchQuery = value.toLowerCase();
                });
              },
              decoration: InputDecoration(
                hintText: 'Rechercher un contact...',
                prefixIcon: const Icon(Icons.search, color: Colors.grey),
                filled: true,
                fillColor: Colors.grey[200],
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30),
                  borderSide: BorderSide.none,
                ),
                contentPadding:
                    const EdgeInsets.symmetric(vertical: 0, horizontal: 20),
              ),
            ),
          ),
          Expanded(
            child: _buildChatsList(),
          ),
        ],
      ),
     /*  floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const ContactsList()),
          );
        },
        backgroundColor: Color(0xFF296e48),
        child: const Icon(Icons.message, color: Colors.white),
      ), */
    );
  }

  Widget _buildChatsList() {
    final currentUserId = _auth.currentUser!.uid;

    return StreamBuilder<QuerySnapshot>(
      stream: _firestore
          .collection("chat_rooms")
          .where('participants', arrayContains: currentUserId)
          .snapshots(),
      builder: (context, chatRoomsSnapshot) {
        if (chatRoomsSnapshot.hasError) {
          return Center(child: Text('Erreur: ${chatRoomsSnapshot.error}'));
        }

        if (chatRoomsSnapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (!chatRoomsSnapshot.hasData ||
            chatRoomsSnapshot.data!.docs.isEmpty) {
          return const Center(
            child: Text(
              'Aucune conversation. Commencez Ã  discuter!',
              style: TextStyle(color: Colors.grey),
            ),
          );
        }

        final chatRoomDocs = chatRoomsSnapshot.data!.docs;

        return ListView.builder(
          itemCount: chatRoomDocs.length,
          itemBuilder: (context, index) {
            final chatRoomData =
                chatRoomDocs[index].data() as Map<String, dynamic>;
            final chatRoomId = chatRoomDocs[index].id;

            final participants =
                List<String>.from(chatRoomData['participants'] ?? []);
            final otherUserId = participants.firstWhere(
              (id) => id != currentUserId,
              orElse: () => '',
            );

            if (otherUserId.isEmpty) return const SizedBox.shrink();

            final isDoctor =
                chatRoomData['participantRoles']?[otherUserId] == 'doctor';

            return FutureBuilder<DocumentSnapshot>(
              future: isDoctor
                  ? _firestore.collection('doctors').doc(otherUserId).get()
                  : _firestore.collection('users').doc(otherUserId).get(),
              builder: (context, userSnapshot) {
                if (!userSnapshot.hasData) {
                  return const ListTile(
                    leading: CircleAvatar(child: Icon(Icons.person)),
                    title: Text('Chargement...'),
                  );
                }

                final userData =
                    userSnapshot.data!.data() as Map<String, dynamic>?;
                if (userData == null) return const SizedBox.shrink();

                final String firstName = userData['prenom'] ??
                    userData['firstName'] ??
                    'Utilisateur';
                final String lastName =
                    userData['nom'] ?? userData['lastName'] ?? '';
                final String fullName = '$firstName $lastName';
                final String? photoUrl =
                    userData['image'] ?? userData['imageUrl'];

                if (_searchQuery.isNotEmpty &&
                    !fullName.toLowerCase().contains(_searchQuery)) {
                  return const SizedBox.shrink();
                }

                return StreamBuilder<QuerySnapshot>(
                  stream: _firestore
                      .collection('chat_rooms')
                      .doc(chatRoomId)
                      .collection('messages')
                      .orderBy('createdAt', descending: true)
                      .limit(1)
                      .snapshots(),
                  builder: (context, messageSnapshot) {
                    String lastMessage = '';
                    String timeString = '';
                    bool isUnread = false;

                    if (messageSnapshot.hasData &&
                        messageSnapshot.data!.docs.isNotEmpty) {
                      final messageData = messageSnapshot.data!.docs.first
                          .data() as Map<String, dynamic>;
                      lastMessage = messageData['messageText'] ?? '';

                      if (messageData['createdAt'] != null) {
                        final timestamp = messageData['createdAt'] as Timestamp;
                        final dateTime = timestamp.toDate();
                        final now = DateTime.now();

                        if (dateTime.day == now.day &&
                            dateTime.month == now.month &&
                            dateTime.year == now.year) {
                          timeString = DateFormat('HH:mm').format(dateTime);
                        } else if (dateTime
                            .isAfter(now.subtract(const Duration(days: 7)))) {
                          timeString = DateFormat('E').format(dateTime);
                        } else {
                          timeString = DateFormat('dd/MM').format(dateTime);
                        }

                        final readBy =
                            List<String>.from(messageData['readBy'] ?? []);
                        isUnread = !readBy.contains(currentUserId) &&
                            messageData['senderId'] != currentUserId;
                      }
                    }

                    return ListTile(
                      leading: Stack(
                        children: [
                          CircleAvatar(
                            radius: 25,
                            backgroundImage: photoUrl != null &&
                                    photoUrl.isNotEmpty
                                ? NetworkImage(photoUrl)
                                : const AssetImage('assets/default_avatar.png')
                                    as ImageProvider,
                          ),
                          if (userData['isOnline'] == true)
                            Positioned(
                              right: 0,
                              bottom: 0,
                              child: Container(
                                width: 12,
                                height: 12,
                                decoration: BoxDecoration(
                                  color: Colors.green,
                                  borderRadius: BorderRadius.circular(6),
                                  border:
                                      Border.all(color: Colors.white, width: 2),
                                ),
                              ),
                            ),
                        ],
                      ),
                      title: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              fullName,
                              style: TextStyle(
                                fontWeight: isUnread
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                          Text(
                            timeString,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                      subtitle: Row(
                        children: [
                          Expanded(
                            child: Text(
                              lastMessage,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color:
                                    isUnread ? Colors.black : Colors.grey[600],
                                fontWeight: isUnread
                                    ? FontWeight.w500
                                    : FontWeight.normal,
                              ),
                            ),
                          ),
                          if (isUnread)
                            Container(
                              margin: const EdgeInsets.only(left: 5),
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                color: Color(0xFF296e48),
                                borderRadius: BorderRadius.circular(5),
                              ),
                            ),
                        ],
                      ),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => ChatScreen(
                              receiverUserId: otherUserId,
                              receiverUserFirstname: fullName,
                              receiverPhotoUrl: photoUrl,
                              isOnline: userData['isOnline'] == true,
                            ),
                          ),
                        );
                      },
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }
}

class ContactsList extends StatefulWidget {
  const ContactsList({super.key});

  @override
  State<ContactsList> createState() => _ContactsListState();
}

class _ContactsListState extends State<ContactsList> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Contacts', style: TextStyle(color: Colors.black)),
        backgroundColor: Colors.white,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              cursorColor: Colors.grey,
              controller: _searchController,
              onChanged: (value) {
                setState(() {
                  _searchQuery = value.toLowerCase();
                });
              },
              decoration: InputDecoration(
                hintText: 'Rechercher un contact...',
                prefixIcon: const Icon(Icons.search, color: Colors.grey),
                filled: true,
                fillColor: Colors.grey[200],
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          Expanded(
            child: _buildUserList(),
          ),
        ],
      ),
    );
  }

  Widget _buildUserList() {
    final FirebaseAuth auth = FirebaseAuth.instance;
    // final currentUserRole = auth.currentUser?.displayName == 'locataire' ? 'locataire' : 'proprietaire';
    final currentUserRole = 'propretaire';

    // final collectionToQuery = currentUserRole == 'doctor' ? 'users' : 'doctors';
    final collectionToQuery = 'users';

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection(collectionToQuery)
          .where('role', isEqualTo: currentUserRole)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Text('Une erreur est survenue');
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        return ListView(
          children: snapshot.data!.docs
              .map<Widget>((doc) => _buildUserListItem(doc))
              .toList(),
        );
      },
    );
  }

  Widget _buildUserListItem(DocumentSnapshot document) {
    Map<String, dynamic> data = document.data()! as Map<String, dynamic>;

    final String firstName = data['prenom'] ?? 'Utilisateur';
    final String lastName = data['nom'] ?? '';
    final String fullName = '$firstName $lastName';
    final String? photoUrl = data['image'] ?? data['imageUrl'];
    // final String? specialization = data['specialization'];

    if (_searchQuery.isNotEmpty &&
        !fullName.toLowerCase().contains(_searchQuery)) {
      return const SizedBox.shrink();
    }

    return ListTile(
      leading: CircleAvatar(
        radius: 25,
        backgroundImage: photoUrl != null && photoUrl.isNotEmpty
            ? NetworkImage(photoUrl)
            : const AssetImage('assets/default_avatar.png') as ImageProvider,
      ),
      title: Text(fullName),
      // subtitle: specialization != null ? Text(specialization) : null,
      trailing: const Icon(Iconsax.message_outline, color: Color(0xFF296e48)),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ChatScreen(
              receiverUserId: document.id,
              receiverUserFirstname: firstName,
              receiverPhotoUrl: photoUrl,
              isOnline: data['isOnline'] == true,
            ),
          ),
        );
      },
    );
  }
}