import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart'; // Used for formatting dates

class AdminOrderScreen extends StatefulWidget {
  const AdminOrderScreen({super.key});

  @override
  State<AdminOrderScreen> createState() => _AdminOrderScreenState();
}

class _AdminOrderScreenState extends State<AdminOrderScreen> {
  // Firestore instance
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Function that updates the order status in Firestore
  // Modified to accept userId
  Future<void> _updateOrderStatus(String orderId, String newStatus, String userId) async {
    try {
      // Update the order status
      await _firestore.collection('orders').doc(orderId).update({
        'status': newStatus,
      });

      // Create a new notification document for the user
      await _firestore.collection('notifications').add({
        'userId': userId, // The user to notify
        'title': 'Order Status Updated',
        'body': 'Your order ($orderId) has been updated to "$newStatus".',
        'orderId': orderId,
        'createdAt': FieldValue.serverTimestamp(),
        'isRead': false, // Mark as unread
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Order status updated!')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to update status: $e')),
      );
    }
  }

  // Shows a dialog that allows the admin to select a new order status
  // Modified to accept userId
  void _showStatusDialog(String orderId, String currentStatus, String userId) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        // List of all valid order statuses
        const statuses = [
          'Pending',
          'Processing',
          'Shipped',
          'Delivered',
          'Cancelled'
        ];

        return AlertDialog(
          title: const Text('Update Order Status'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: statuses.map((status) {
              // Create a button for each status option
              return ListTile(
                title: Text(status),
                // Display a checkmark on the current status
                trailing: currentStatus == status
                    ? const Icon(Icons.check)
                    : null,
                onTap: () {
                  // Call update function with userId
                  _updateOrderStatus(orderId, status, userId);
                  Navigator.of(dialogContext).pop(); // Close dialog
                },
              );
            }).toList(),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Close'),
            )
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Orders'),
      ),
      body: Container(
        color: const Color(0xFFD9CBAE), // Background color
        child: StreamBuilder<QuerySnapshot>(
          // Query all orders, sorted by creation time (newest first)
          stream: _firestore
              .collection('orders')
              .orderBy('createdAt', descending: true)
              .snapshots(),

          builder: (context, snapshot) {
            // State handling: loading, error, no data
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return Center(child: Text('Error: ${snapshot.error}'));
            }
            if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
              return const Center(child: Text('No orders found.'));
            }

            // Orders retrieved
            final orders = snapshot.data!.docs;

            return ListView.builder(
              itemCount: orders.length,
              itemBuilder: (context, index) {
                final order = orders[index];
                final orderData = order.data() as Map<String, dynamic>;

                // Format the order timestamp
                final Timestamp timestamp = orderData['createdAt'];
                final String formattedDate = DateFormat('MM/dd/yyyy hh:mm a')
                    .format(timestamp.toDate());

                // Order status
                final String status = orderData['status'];

                // Get userId for notification use
                final String userId = orderData['userId'] ?? 'Unknown User';

                return Card(
                  margin: const EdgeInsets.all(8.0),
                  child: ListTile(
                    title: Text(
                      'Order ID: ${order.id}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                    subtitle: Text(
                        'User: $userId\n'
                            'Total: ₱${(orderData['totalPrice']).toStringAsFixed(2)} | Date: $formattedDate'
                    ),
                    isThreeLine: true,

                    // Status with colored label
                    trailing: Chip(
                      label: Text(
                        status,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      backgroundColor:
                      status == 'Pending' ? Colors.orange :
                      status == 'Processing' ? Colors.blue :
                      status == 'Shipped' ? Colors.deepPurple :
                      status == 'Delivered' ? Colors.green :
                      Colors.red,
                    ),

                    // Tap to open status update dialog
                    onTap: () {
                      _showStatusDialog(order.id, status, userId);
                    },
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
