import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:ecommerce_app/screens/chat_screen.dart';
import 'package:flutter/material.dart';

class AdminChatListScreen extends StatelessWidget {
  const AdminChatListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Active Chats'),
      ),
      body: Container(
        color: const Color(0xFFD9CBAE), //  Kulay ng background ng admin chat list
        child: StreamBuilder<QuerySnapshot>(
          //  Kinukuha ang lahat ng chat rooms at inaayos base sa pinakahuling mensahe
          stream: FirebaseFirestore.instance
              .collection('chats')
              .orderBy('lastMessageAt', descending: true)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return Center(
                  child: Text('May error: ${snapshot.error}\n\n(Baka kulang ng Firestore Index)')
              );
            }
            if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
              return const Center(child: Text('Walang active na chat.'));
            }

            final chatDocs = snapshot.data!.docs;
            return ListView.builder(
              itemCount: chatDocs.length,
              itemBuilder: (context, index) {
                final chatDoc = chatDocs[index];
                final chatData = chatDoc.data() as Map<String, dynamic>;

                final String userId = chatDoc.id;
                final String userEmail = chatData['userEmail'] ?? 'User ID: $userId';
                final String lastMessage = chatData['lastMessage'] ?? '...';

                // Bilang ng hindi pa nababasang mensahe ng admin
                final int unreadCount = chatData['unreadByAdminCount'] ?? 0;

                return ListTile(
                  leading: const Icon(Icons.person),
                  title: Text(
                    userEmail,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    lastMessage,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),

                  // Magpapakita lang ng badge kung may unread messages si admin
                  trailing: unreadCount > 50
                      ? Badge(
                    label: Text('$unreadCount'),
                    child: const Icon(Icons.arrow_forward_ios),
                  )
                      : const Icon(Icons.arrow_forward_ios),

                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) => ChatScreen(
                          chatRoomId: userId,
                          userName: userEmail,
                        ),
                      ),
                    );
                  },
                );
              },
            );
          },
        ),
      ),
    );
  }
}
