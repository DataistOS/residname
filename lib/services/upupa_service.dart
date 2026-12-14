// lib/services/upupa_service.dart
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:upupa_dart/upupa_dart.dart';
import '../models/product_model.dart';

class UpupaService {
  static const String productCollection = 'products';
  static const String contactCollection = 'daftarche';
  static const String invoiceCollection = 'residname';

  late final UpupaClient client;

  UpupaService() {
    final String? url = dotenv.env['UPUPA_URL'];
    if (url == null || url.isEmpty) {
      throw Exception('UPUPA_URL must be set in .env');
    }

    final authStore = AuthStore();
    final String? token = dotenv.env['UPUPA_TOKEN'];
    if (token != null && token.isNotEmpty) {
      authStore.save(token);
    }

    client = UpupaClient(url, authStore: authStore);
  }

  Future<Product?> getProductByBarcode(String barcode) async {
    final target = barcode.trim();
    if (target.isEmpty) return null;

    try {
      final allProducts = await getProducts(onlyActive: false, perPage: 200);
      for (final product in allProducts) {
        if (product.barcode.trim() == target) {
          return product;
        }
      }

      final records = await client.records.getList(
        productCollection,
        filter: 'barcode = "$target"',
        perPage: 1,
      );
      if (records.isEmpty) return null;
      return Product.fromRecord(records.first);
    } catch (e) {
      debugPrint('getProductByBarcode error: $e');
      return null;
    }
  }

  Future<List<Product>> getProducts({
    String? search,
    bool onlyActive = true,
    int perPage = 100,
  }) async {
    try {
      final filters = <String>[
        if (onlyActive) 'is_active = true',
        if (search != null && search.trim().isNotEmpty)
          'name ~ "${search.trim()}"',
      ];
      final records = await client.records.getList(
        productCollection,
        filter: filters.isEmpty ? null : filters.join(' && '),
        perPage: perPage,
      );
      return records.map(Product.fromRecord).toList();
    } on UpupaException catch (e) {
      throw Exception(
        'خطای دریافت محصولات (${e.statusCode ?? ''}): ${e.message}',
      );
    }
  }

  Future<List<ContactItem>> getContacts({
    String? search,
    int perPage = 100,
  }) async {
    try {
      final filter = (search != null && search.trim().isNotEmpty)
          ? 'name ~ "${search.trim()}"'
          : null;
      final records = await client.records.getList(
        contactCollection,
        filter: filter,
        perPage: perPage,
      );
      return records.map(ContactItem.fromRecord).toList();
    } on UpupaException catch (e) {
      throw Exception(
        'خطای دریافت مخاطبین دفترچه (${e.statusCode ?? ''}): ${e.message}',
      );
    }
  }

  Future<void> createInvoice({
    required List<Map<String, dynamic>> items,
    required num totalAmount,
    ContactItem? contact,
    String? invoiceNumber,
    String? note,
  }) async {
    final resolvedNote = (note != null && note.trim().isNotEmpty)
        ? note.trim()
        : (contact != null
              ? 'فاکتور برای ${contact.name} - رسیدنامه'
              : 'فروش عمومی - رسیدنامه');

    final body = <String, dynamic>{
      if (invoiceNumber != null && invoiceNumber.trim().isNotEmpty)
        'invoice_number': invoiceNumber.trim(),
      'items': items,
      'total_amount': totalAmount,
      'payment_method': 'pos',
      'payment_status': 'paid',
      'status': 'delivered',
      if (contact != null) 'customer_id': contact.id,
      'note': resolvedNote,
    };

    try {
      await client.records.create(invoiceCollection, body);
    } on UpupaException catch (e) {
      throw Exception('خطای هدهد (${e.statusCode ?? ''}): ${e.message}');
    }
  }

  Future<List<InvoiceRecordModel>> getInvoiceHistory() async {
    try {
      final records = await client.records.getList(
        invoiceCollection,
        sort: '-created',
        perPage: 100,
      );
      return records.map(InvoiceRecordModel.fromRecord).toList();
    } on UpupaException catch (e) {
      throw Exception(
        'خطای دریافت تاریخچه فاکتورها (${e.statusCode ?? ''}): ${e.message}',
      );
    }
  }

  void dispose() {
    client.dispose();
  }
}
