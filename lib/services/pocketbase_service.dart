import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/io_client.dart';
import 'package:pocketbase/pocketbase.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/product_model.dart';

class PocketBaseService {
  late PocketBase pb;
  late IOClient _ioClient;

  PocketBaseService() {
    final String? url = dotenv.env['POCKETBASE_URL'];

    if (url == null || url.isEmpty) {
      throw Exception("POCKETBASE_URL must be set in .env");
    }

    final authStore = AsyncAuthStore(
      save: (String data) async =>
          (await SharedPreferences.getInstance()).setString('pb_auth', data),
      initial: null,
    );

    final httpClient = HttpClient()
      ..badCertificateCallback =
          ((X509Certificate cert, String host, int port) => true);
    _ioClient = IOClient(httpClient);

    pb = PocketBase(
      url,
      authStore: authStore,
      httpClientFactory: () => _ioClient,
    );

    _initAuth();
  }

  Future<void> _initAuth() async {
    final prefs = await SharedPreferences.getInstance();
    final authData = prefs.getString('pb_auth');
    if (authData != null) {
      try {
        pb.authStore.save(authData, null);
      } catch (e) {
        debugPrint("Error restoring auth: $e");
      }
    }
  }

  bool get isAuthenticated => pb.authStore.isValid;

  Future<bool> login(String nationalCode, String password) async {
    try {
      final authData = await pb
          .collection('users')
          .authWithPassword(nationalCode, password);
      return authData.record.data['isAdmin'] == true;
    } catch (e) {
      debugPrint("Login error: $e");
      return false;
    }
  }

  void logout() => pb.authStore.clear();

  Future<Product?> getProductByBarcode(String barcode) async {
    try {
      final records = await pb
          .collection('products')
          .getList(filter: 'barcode = "$barcode"', perPage: 1);
      return records.items.isNotEmpty
          ? Product.fromJson(records.items.first.data)
          : null;
    } catch (e) {
      return null;
    }
  }

  Future<void> createPosOrder(
    List<Map<String, dynamic>> items,
    num totalAmount,
  ) async {
    if (!pb.authStore.isValid) {
      throw Exception("AUTH_EXPIRED");
    }

    final body = {
      "user": pb.authStore.model?.id,
      "items": items,
      "total_amount": totalAmount,
      "status": "delivered",
      "payment_status": "paid",
      "payment_method": "pos",
      "shipping_address": {"note": "فروش حضوری - رسیدنامه"},
    };
    await pb.collection('orders').create(body: body);
  }

  Future<List<RecordModel>> getPosHistory() async {
    if (!pb.authStore.isValid) return [];
    return await pb
        .collection('orders')
        .getFullList(
          filter:
              'payment_method = "pos" && user = "${pb.authStore.model?.id}"',
          sort: '-created',
        );
  }
}
