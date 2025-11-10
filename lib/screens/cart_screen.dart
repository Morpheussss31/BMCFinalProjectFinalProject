import 'package:ecommerce_app/providers/cart_provider.dart';
import 'package:ecommerce_app/screens/payment_screen.dart'; // Screen for payment
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

// Cart screen widget
class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Gets cart data and updates UI when it changes
    final cart = Provider.of<CartProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('𝐘𝐨𝐮𝐫 𝐂𝐚𝐫𝐭'),
      ),
      body: Container(
        color: const Color(0xFFD9CBAE), // Background color
        child: Column(
          children: [
            // Shows cart items or empty message
            Expanded(
              child: cart.items.isEmpty
                  ? const Center(child: Text('Your cart is empty.'))
                  : ListView.builder(
                itemCount: cart.items.length,
                itemBuilder: (context, index) {
                  final cartItem = cart.items[index];
                  return ListTile(
                    leading: CircleAvatar(
                      // Small placeholder circle with first letter
                      child: Text(cartItem.name[0]),
                    ),
                    title: Text(cartItem.name),
                    subtitle: Text('Qty: ${cartItem.quantity}'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Shows total for this item
                        Text(
                          '₱${(cartItem.price * cartItem.quantity).toStringAsFixed(2)}',
                        ),
                        // Remove item button
                        IconButton(
                          icon: const Icon(Icons.delete, color: Colors.pink),
                          onPressed: () {
                            cart.removeItem(cartItem.id);
                          },
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),

            // Price summary card: subtotal, VAT, total
            Card(
              margin: const EdgeInsets.all(16),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Subtotal:', style: TextStyle(fontSize: 16)),
                        Text('₱${cart.subtotal.toStringAsFixed(2)}',
                            style: const TextStyle(fontSize: 16)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('VAT (12%):', style: TextStyle(fontSize: 16)),
                        Text('₱${cart.vat.toStringAsFixed(2)}',
                            style: const TextStyle(fontSize: 16)),
                      ],
                    ),
                    const Divider(height: 20, thickness: 1),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Total:',
                            style: TextStyle(
                                fontSize: 20, fontWeight: FontWeight.bold)),
                        Text(
                          '₱${cart.totalPriceWithVat.toStringAsFixed(2)}',
                          style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Colors.deepPurple),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // Payment button
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size.fromHeight(50), // Full-width button
                ),
                // Disabled when cart is empty
                onPressed: cart.items.isEmpty
                    ? null
                    : () {
                  // Goes to payment screen
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => PaymentScreen(
                        // Sends total amount including VAT
                        totalAmount: cart.totalPriceWithVat,
                      ),
                    ),
                  );
                },
                child: const Text('Proceed to Payment'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
