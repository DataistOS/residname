// lib/models/product_model.dart
import 'package:upupa_dart/upupa_dart.dart';

class Product {
  final String id;
  final String name;
  final num price;
  final num stock;
  final String barcode;
  final bool isActive;

  Product({
    required this.id,
    required this.name,
    required this.price,
    this.stock = 0,
    this.barcode = '',
    this.isActive = true,
  });

  factory Product.fromJson(Map<String, dynamic> json) {
    final rawPrice = json['price'];
    final num priceVal = rawPrice is num
        ? rawPrice
        : num.tryParse(rawPrice?.toString() ?? '') ?? 0;

    final rawStock = json['stock'];
    final num stockVal = rawStock is num
        ? rawStock
        : num.tryParse(rawStock?.toString() ?? '') ?? 0;

    return Product(
      id: (json['id'] as String?) ?? '',
      name: (json['name'] as String?) ?? 'بدون نام',
      price: priceVal,
      stock: stockVal,
      barcode: (json['barcode'] as String?) ?? '',
      isActive: (json['is_active'] as bool?) ?? true,
    );
  }

  factory Product.fromRecord(Record record) {
    final d = record.data;
    final rawPrice = d['price'];
    final num priceVal = rawPrice is num
        ? rawPrice
        : num.tryParse(rawPrice?.toString() ?? '') ?? 0;

    final rawStock = d['stock'];
    final num stockVal = rawStock is num
        ? rawStock
        : num.tryParse(rawStock?.toString() ?? '') ?? 0;

    return Product(
      id: record.id.isNotEmpty ? record.id : ((d['id'] as String?) ?? ''),
      name: (d['name'] as String?) ?? 'بدون نام',
      price: priceVal,
      stock: stockVal,
      barcode: (d['barcode'] as String?) ?? '',
      isActive: (d['is_active'] as bool?) ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'price': price,
      'stock': stock,
      if (barcode.isNotEmpty) 'barcode': barcode,
      'is_active': isActive,
    };
  }
}

class ContactItem {
  final String id;
  final String name;
  final String? phones;
  final String? company;

  ContactItem({
    required this.id,
    required this.name,
    this.phones,
    this.company,
  });

  factory ContactItem.fromRecord(Record record) {
    final d = record.data;
    final rawName = (d['name'] as String?)?.trim();
    final rawCompany = (d['company'] as String?)?.trim();
    final rawPhones = (d['phones'] as String?)?.trim();

    final resolvedName = (rawName != null && rawName.isNotEmpty)
        ? rawName
        : (rawCompany != null && rawCompany.isNotEmpty)
        ? rawCompany
        : 'مخاطب ${record.id}';

    return ContactItem(
      id: record.id,
      name: resolvedName,
      phones: (rawPhones != null && rawPhones.isNotEmpty) ? rawPhones : null,
      company: (rawCompany != null && rawCompany.isNotEmpty)
          ? rawCompany
          : null,
    );
  }
}

class InvoiceRecordModel {
  final String id;
  final String? invoiceNumber;
  final num totalAmount;
  final String? customerId;
  final String? note;
  final DateTime? created;

  InvoiceRecordModel({
    required this.id,
    this.invoiceNumber,
    required this.totalAmount,
    this.customerId,
    this.note,
    this.created,
  });

  factory InvoiceRecordModel.fromRecord(Record record) {
    final d = record.data;
    final rawAmount = d['total_amount'];
    num amount = 0;
    if (rawAmount is num) {
      amount = rawAmount;
    } else if (rawAmount != null) {
      amount = num.tryParse(rawAmount.toString()) ?? 0;
    }

    final rawCust = (d['customer_id'] as String?)?.trim();
    final rawNote = (d['note'] as String?)?.trim();
    final rawInvNum = (d['invoice_number'] as String?)?.trim();

    return InvoiceRecordModel(
      id: record.id,
      invoiceNumber: (rawInvNum != null && rawInvNum.isNotEmpty)
          ? rawInvNum
          : null,
      totalAmount: amount,
      customerId: (rawCust != null && rawCust.isNotEmpty) ? rawCust : null,
      note: (rawNote != null && rawNote.isNotEmpty) ? rawNote : null,
      created: record.created,
    );
  }

  String get formattedDate {
    if (created == null) return '-';
    final iso = created!.toIso8601String();
    return iso.contains('T') ? iso.split('T').first : iso;
  }
}
