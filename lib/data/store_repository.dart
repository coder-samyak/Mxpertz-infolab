import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'home_content.dart';

class StoreRepository {
  StoreRepository({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _auth = auth ?? FirebaseAuth.instance,
      _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> _userCollection(String name) {
    final user = _auth.currentUser;
    if (user == null) throw StateError('Sign in to use the store.');
    return _firestore.collection('users').doc(user.uid).collection(name);
  }

  Stream<List<CartEntry>> watchCart() => _userCollection('cart')
      .snapshots()
      .map((snapshot) => snapshot.docs.map(CartEntry.fromDocument).toList());

  Stream<Set<String>> watchFavorites() => _userCollection('favorites')
      .snapshots()
      .map((snapshot) => snapshot.docs.map((document) => document.id).toSet());

  Future<void> toggleFavorite(HomeProduct product, {required bool isFavorite}) {
    final reference = _userCollection('favorites').doc(product.id);
    if (isFavorite) return reference.delete();
    return reference.set({
      'productId': product.id,
      'name': product.name,
      'imageAsset': product.imageAsset,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> addToCart(HomeProduct product) async {
    final reference = _userCollection('cart').doc(product.id);
    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(reference);
      final quantity = (snapshot.data()?['quantity'] as num?)?.toInt() ?? 0;
      transaction.set(reference, {
        'productId': product.id,
        'name': product.name,
        'imageAsset': product.imageAsset,
        'price': product.price,
        'currencySymbol': product.currencySymbol,
        'quantity': quantity + 1,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> setQuantity(String productId, int quantity) async {
    final reference = _userCollection('cart').doc(productId);
    if (quantity <= 0) {
      await reference.delete();
    } else {
      await reference.update({
        'quantity': quantity,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
  }

  Future<void> removeFromCart(String productId) =>
      _userCollection('cart').doc(productId).delete();

  Future<void> checkout(List<CartEntry> entries) async {
    if (entries.isEmpty) throw StateError('Your cart is empty.');
    final cart = _userCollection('cart');
    final order = _userCollection('orders').doc();
    final total = entries.fold<double>(
      0,
      (sum, item) => sum + item.price * item.quantity,
    );

    await _firestore.runTransaction((transaction) async {
      transaction.set(order, {
        'items': entries.map((item) => item.toMap()).toList(),
        'total': total,
        'status': 'placed',
        'createdAt': FieldValue.serverTimestamp(),
      });
      for (final item in entries) {
        transaction.delete(cart.doc(item.id));
      }
    });
  }

  Stream<List<SupportMessage>> watchMessages() => _userCollection('messages')
      .orderBy('createdAt')
      .snapshots()
      .map(
        (snapshot) => snapshot.docs.map(SupportMessage.fromDocument).toList(),
      );

  Future<void> sendMessage(String text) async {
    final user = _auth.currentUser;
    if (user == null) throw StateError('Sign in to send a message.');
    final message = text.trim();
    if (message.isEmpty) return;
    await _userCollection('messages').add({
      'text': message,
      'senderId': user.uid,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}

class CartEntry {
  const CartEntry({
    required this.id,
    required this.name,
    required this.imageAsset,
    required this.price,
    required this.currencySymbol,
    required this.quantity,
  });

  factory CartEntry.fromDocument(
    QueryDocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data();
    return CartEntry(
      id: document.id,
      name: data['name'] as String? ?? document.id,
      imageAsset: data['imageAsset'] as String? ?? '',
      price: (data['price'] as num?)?.toDouble() ?? 0,
      currencySymbol: data['currencySymbol'] as String? ?? r'$',
      quantity: (data['quantity'] as num?)?.toInt() ?? 1,
    );
  }

  final String id;
  final String name;
  final String imageAsset;
  final double price;
  final String currencySymbol;
  final int quantity;

  Map<String, dynamic> toMap() => {
    'productId': id,
    'name': name,
    'imageAsset': imageAsset,
    'price': price,
    'currencySymbol': currencySymbol,
    'quantity': quantity,
  };
}

class SupportMessage {
  const SupportMessage({required this.id, required this.text});

  factory SupportMessage.fromDocument(
    QueryDocumentSnapshot<Map<String, dynamic>> document,
  ) {
    return SupportMessage(
      id: document.id,
      text: document.data()['text'] as String? ?? '',
    );
  }

  final String id;
  final String text;
}
