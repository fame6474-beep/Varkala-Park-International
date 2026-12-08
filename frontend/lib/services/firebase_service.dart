import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import '../firebase_options.dart';
import '../models/models.dart';

class FirebaseService {
  bool _initialized = false;
  bool get isConnected => _initialized;

  String? fcmToken;
  String statusMessage =
      'POS Ready • Add Firebase keys in firebase_options.dart for multi-device sync';

  FirebaseFirestore? get _db =>
      _initialized ? FirebaseFirestore.instance : null;
  FirebaseAuth? get _auth => _initialized ? FirebaseAuth.instance : null;

  Future<void> init({
    void Function(String title, String body)? onForegroundMessage,
  }) async {
    if (!DefaultFirebaseOptions.isConfigured) {
      _initialized = false;
      statusMessage =
          'POS Ready (Add Firebase keys in firebase_options.dart for live multi-device Firestore sync)';
      return;
    }

    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      _initialized = true;
      statusMessage = 'Connected • Firebase Real-Time Instant Sync Active';

      // Initialize Firebase Cloud Messaging (FCM)
      try {
        final messaging = FirebaseMessaging.instance;
        await messaging.requestPermission(
          alert: true,
          badge: true,
          sound: true,
        );
        if (!kIsWeb) {
          fcmToken = await messaging.getToken();
        }
        FirebaseMessaging.onMessage.listen((RemoteMessage message) {
          final title = message.notification?.title ?? 'Bar POS Alert';
          final body = message.notification?.body ?? '';
          if (onForegroundMessage != null) {
            onForegroundMessage(title, body);
          }
        });
      } catch (e) {
        debugPrint('FCM setup skipped: $e');
      }
    } catch (e) {
      _initialized = false;
      statusMessage = 'Firebase connection error: $e';
      debugPrint('Firebase init error: $e');
    }
  }

  Stream<List<Product>>? productsStream() {
    if (_db == null) return null;
    return _db!.collection('products').snapshots().map((snap) {
      return snap.docs.map((d) => Product.fromMap(d.data())).toList();
    });
  }

  Stream<List<KOTTicket>>? kotsStream() {
    if (_db == null) return null;
    return _db!
        .collection('kots')
        .orderBy('createdAt', descending: true)
        .limit(50)
        .snapshots()
        .map((snap) {
      return snap.docs.map((d) => KOTTicket.fromMap(d.data())).toList();
    });
  }

  Stream<List<BillOrder>>? ordersStream() {
    if (_db == null) return null;
    return _db!
        .collection('orders')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) {
      return snap.docs.map((d) => BillOrder.fromMap(d.data())).toList();
    });
  }

  Future<void> deleteOrder(String orderId) async {
    if (_db == null) return;
    await _db!.collection('orders').doc(orderId).delete();
  }

  Future<void> seedProductsIfEmpty(List<Product> defaults) async {
    if (_db == null) return;
    final snap = await _db!.collection('products').limit(1).get();
    if (snap.docs.isEmpty) {
      final batch = _db!.batch();
      for (final p in defaults) {
        batch.set(_db!.collection('products').doc(p.id), p.toMap());
      }
      await batch.commit();
    }
  }

  Future<void> syncCheckout({
    required BillOrder order,
    required List<KOTTicket> kots,
    required List<Product> updatedProducts,
  }) async {
    if (_db == null) throw Exception('Firebase not connected');
    final batch = _db!.batch();

    batch.set(
      _db!.collection('orders').doc(order.id),
      order.toMap()..['syncedToFirebase'] = true,
    );

    for (final kot in kots) {
      batch.set(_db!.collection('kots').doc(kot.id), kot.toMap());
    }

    for (final p in updatedProducts) {
      batch.set(
        _db!.collection('products').doc(p.id),
        p.toMap(),
        SetOptions(merge: true),
      );
    }

    await batch.commit();
  }

  Future<void> syncRestock(Product product) async {
    if (_db == null) throw Exception('Firebase not connected');
    await _db!
        .collection('products')
        .doc(product.id)
        .set(product.toMap(), SetOptions(merge: true));
  }

  Future<void> syncKOTStatus(String kotId, KOTStatus status) async {
    if (_db == null) throw Exception('Firebase not connected');
    await _db!
        .collection('kots')
        .doc(kotId)
        .set({'status': status.name}, SetOptions(merge: true));
  }

  Future<User?> signInWithEmail(String email, String password) async {
    if (_auth == null) return null;
    final cred = await _auth!.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    return cred.user;
  }

  Future<void> signOut() async {
    await _auth?.signOut();
  }
}
