// lib/screens/history_screen.dart
import 'package:flutter/material.dart';
import '../models/product_model.dart';
import '../services/upupa_service.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  late final UpupaService _upupaService;
  late Future<List<PosOrderModel>> _historyFuture;

  @override
  void initState() {
    super.initState();
    _upupaService = UpupaService();
    _historyFuture = _upupaService.getPosHistory();
  }

  @override
  void dispose() {
    _upupaService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('تاریخچه فروش')),
      body: FutureBuilder<List<PosOrderModel>>(
        future: _historyFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Text('خطا در دریافت اطلاعات: ${snapshot.error}'),
            );
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('فاکتوری ثبت نشده است.'));
          }

          final orders = snapshot.data!;
          return ListView.builder(
            itemCount: orders.length,
            itemBuilder: (context, index) {
              final order = orders[index];

              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                child: ListTile(
                  leading: const Icon(
                    Icons.receipt_long,
                    color: Colors.blueAccent,
                  ),
                  title: Text('${order.totalAmount.toInt()} تومان'),
                  subtitle: Text('تاریخ ثبت: ${order.formattedDate}'),
                  trailing: const Icon(Icons.chevron_right),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
