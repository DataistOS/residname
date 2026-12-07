// models/product_model.dart
import 'package:upupa_dart/upupa_dart.dart';

class Product {
  final String id;
  final String name;
  final num price;
  final String barcode;

  Product({
    required this.id,
    required this.name,
    required this.price,
    required this.barcode,
  });

  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? 'بدون نام',
      price: (json['price'] as num?) ?? 0,
      barcode: json['barcode'] as String? ?? '',
    );
  }

  factory Product.fromRecord(Record record) {
    final d = record.data;
    return Product(
      id: (d['id'] as String?) ?? record.id,
      name: (d['name'] as String?) ?? 'بدون نام',
      price: (d['price'] as num?) ?? 0,
      barcode: (d['barcode'] as String?) ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {'id': id, 'name': name, 'price': price, 'barcode': barcode};
  }
}

class PosOrderModel {
  final String id;
  final num totalAmount;
  final DateTime? created;

  PosOrderModel({required this.id, required this.totalAmount, this.created});

  factory PosOrderModel.fromRecord(Record record) {
    final d = record.data;
    final rawAmount = d['total_amount'];
    num amount = 0;
    if (rawAmount is num) {
      amount = rawAmount;
    } else if (rawAmount != null) {
      amount = num.tryParse(rawAmount.toString()) ?? 0;
    }

    return PosOrderModel(
      id: record.id,
      totalAmount: amount,
      created: record.created,
    );
  }

  String get formattedDate {
    if (created == null) return '-';
    final iso = created!.toIso8601String();
    return iso.contains('T') ? iso.split('T').first : iso;
  }
}
