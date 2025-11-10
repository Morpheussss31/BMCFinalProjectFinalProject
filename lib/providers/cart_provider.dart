import 'dart:async'; // Listens to authentication changes (login/logout)
import 'package:flutter/foundation.dart'; // Used for ChangeNotifier (Provider)
import 'package:firebase_auth/firebase_auth.dart'; // Firebase Authentication functions
import 'package:cloud_firestore/cloud_firestore.dart'; // Firestore database functions

// --------------------------
// CART ITEM MODEL
// --------------------------
class CartItem {
  final String id;         // Product ID
  final String name;       // Product name
  final double price;      // Product price
  int quantity;            // How many of this item are in the cart

  CartItem({
    required this.id,
    required this.name,
    required this.price,
    this.quantity = 1, // Default quantity is 1
  });

  // Convert CartItem to JSON for Firestore
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'price': price,
      'quantity': quantity,
    };
  }

  // Create CartItem from Firestore JSON
  factory CartItem.fromJson(Map<String, dynamic> json) {
    return CartItem(
      id: json['id'],
      name: json['name'],
      price: json['price'],
      quantity: json['quantity'],
    );
  }
}

// --------------------------
// CART PROVIDER (STATE + FIRESTORE)
// --------------------------
class CartProvider with ChangeNotifier {
  List<CartItem> _items = [];

  // User-related tracking
  String? _userId;                    // Current logged-in user ID
  StreamSubscription? _authSubscription; // Listens to login/logout events

  // Firebase instances
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  List<CartItem> get items => _items;

  // Calculate subtotal (sum of all price * quantity)
  double get subtotal {
    double total = 0.0;
    for (var item in _items) {
      total += (item.price * item.quantity);
    }
    return total;
  }

  // Compute VAT (12% of subtotal)
  double get vat => subtotal * 0.12;

  // Final total including VAT
  double get totalPriceWithVat => subtotal + vat;

  // Count all items including quantities
  int get itemCount {
    return _items.fold(0, (total, item) => total + item.quantity);
  }

  CartProvider() {
    print('CartProvider initialized');

    // Listen for login / logout changes
    _authSubscription = _auth.authStateChanges().listen((User? user) {
      if (user == null) {
        print('User logged out, clearing cart.');
        _userId = null;
        _items = []; // Remove local cart
      } else {
        print('User logged in: ${user.uid}. Loading cart...');
        _userId = user.uid;
        _fetchCart(); // Load cart from Firestore
      }
      notifyListeners();
    });
  }

  // Load cart items from Firestore
  Future<void> _fetchCart() async {
    if (_userId == null) return;

    try {
      final doc = await _firestore.collection('userCarts').doc(_userId).get();

      if (doc.exists && doc.data()!['cartItems'] != null) {
        final List<dynamic> cartData = doc.data()!['cartItems'];
        _items = cartData.map((item) => CartItem.fromJson(item)).toList();
        print('Cart loaded: ${_items.length} items');
      } else {
        _items = []; // User has no saved cart
      }
    } catch (e) {
      print('Error loading cart: $e');
      _items = []; // Avoid app breaking by returning empty cart
    }

    notifyListeners();
  }

  // Save the current cart to Firestore
  Future<void> _saveCart() async {
    if (_userId == null) return;

    try {
      final List<Map<String, dynamic>> cartData =
      _items.map((item) => item.toJson()).toList();

      await _firestore.collection('userCarts').doc(_userId).set({
        'cartItems': cartData,
      });

      print('Cart saved to Firestore');
    } catch (e) {
      print('Error saving cart: $e');
    }
  }

  // Add item to the cart or increase quantity
  void addItem(String id, String name, double price, int quantity) {
    var index = _items.indexWhere((item) => item.id == id);

    if (index != -1) {
      _items[index].quantity += quantity; // Increase qty if exists
    } else {
      _items.add(CartItem(
        id: id,
        name: name,
        price: price,
        quantity: quantity,
      ));
    }

    _saveCart();
    notifyListeners();
  }

  // Remove item completely from cart
  void removeItem(String id) {
    _items.removeWhere((item) => item.id == id);
    _saveCart();
    notifyListeners();
  }

  // Create a new order document in Firestore
  Future<void> placeOrder() async {
    if (_userId == null || _items.isEmpty) {
      throw Exception('Cart is empty or user is not logged in.');
    }

    try {
      final List<Map<String, dynamic>> cartData =
      _items.map((item) => item.toJson()).toList();

      await _firestore.collection('orders').add({
        'userId': _userId,
        'items': cartData,
        'subtotal': subtotal,
        'vat': vat,
        'totalPrice': totalPriceWithVat,
        'itemCount': itemCount,
        'status': 'Pending',
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('Error placing order: $e');
      throw e;
    }
  }

  // Clear cart locally and in Firestore
  Future<void> clearCart() async {
    _items = [];

    if (_userId != null) {
      try {
        await _firestore.collection('userCarts').doc(_userId).set({
          'cartItems': [],
        });
        print('Cart cleared in Firestore.');
      } catch (e) {
        print('Error clearing Firestore cart: $e');
      }
    }

    notifyListeners();
  }

  // Cancel auth listener when Provider is destroyed
  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }
}
