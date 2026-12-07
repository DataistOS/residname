// lib/services/upupa_service.dart
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:upupa_dart/upupa_dart.dart';
import '../models/product_model.dart';

class UpupaService {
  late final UpupaClient client;

  UpupaService() {
    final String? url = dotenv.env['UPUPA_URL'];
    if (url == null || url.isEmpty) {
      throw Exception("UPUPA_URL must be set in .env");
    }

    final authStore = AuthStore();
    final String? token = dotenv.env['UPUPA_TOKEN'];
    if (token != null && token.isNotEmpty) {
      authStore.save(token);
    }

    client = UpupaClient(url, authStore: authStore);
  }

  Future<Product?> getProductByBarcode(String barcode) async {
    try {
      final records = await client.records.getList(
        'products',
        filter: 'barcode = "$barcode"',
        perPage: 1,
      );
      if (records.isEmpty) return null;
      return Product.fromRecord(records.first);
    } catch (e) {
      debugPrint("getProductByBarcode error: $e");
      return null;
    }
  }

  Future<void> createPosOrder(List<dynamic> items, num totalAmount) async {
    final body = {
      "items": items,
      "total_amount": totalAmount,
      "status": "delivered",
      "payment_status": "paid",
      "payment_method": "pos",
      "shipping_address": {"note": "فروش حضوری - رسیدنامه"},
    };

    try {
      await client.records.create('orders', body);
    } on UpupaException catch (e) {
      throw Exception("خطای هدهد (${e.statusCode ?? ''}): ${e.message}");
    }
  }

  Future<List<PosOrderModel>> getPosHistory() async {
    try {
      final records = await client.records.getList(
        'orders',
        filter: 'payment_method = "pos"',
        sort: '-created',
        perPage: 100,
      );
      return records.map(PosOrderModel.fromRecord).toList();
    } on UpupaException catch (e) {
      throw Exception(
        "خطای دریافت تاریخچه (${e.statusCode ?? ''}): ${e.message}",
      );
    }
  }

  void dispose() {
    client.dispose();
  }
}
