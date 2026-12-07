// lib/main_screen.dart
import 'package:flutter/material.dart';
import 'models/product_model.dart';
import 'services/upupa_service.dart';
import 'screens/history_screen.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  final TextEditingController _barcodeController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  late final UpupaService _upupaService;

  final List<Product> _scannedProducts = [];
  num _totalAmount = 0;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _upupaService = UpupaService();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _focusNode.requestFocus(),
    );
  }

  @override
  void dispose() {
    _barcodeController.dispose();
    _focusNode.dispose();
    _upupaService.dispose();
    super.dispose();
  }

  Future<void> _onBarcodeScanned(String value) async {
    if (value.isEmpty) return;

    final product = await _upupaService.getProductByBarcode(value);

    if (product != null) {
      setState(() {
        _scannedProducts.add(product);
        _totalAmount += product.price;
      });
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('محصولی با این بارکد یافت نشد!'),
          backgroundColor: Colors.red,
        ),
      );
    }

    _barcodeController.clear();
    _focusNode.requestFocus();
  }

  Future<void> _submitPosOrder() async {
    setState(() => _isSaving = true);
    try {
      final itemsJson = _scannedProducts
          .map((p) => {'id': p.id, 'name': p.name, 'price': p.price})
          .toList();

      await _upupaService.createPosOrder(itemsJson, _totalAmount);

      if (mounted) {
        setState(() {
          _scannedProducts.clear();
          _totalAmount = 0;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('فاکتور با موفقیت ثبت شد!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('خطا در ثبت فاکتور: $e'),
          backgroundColor: Colors.orange,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('ثبت فاکتور'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.history),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const HistoryScreen()),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _barcodeController,
              focusNode: _focusNode,
              decoration: const InputDecoration(
                labelText: 'اسکن بارکد...',
                prefixIcon: Icon(Icons.qr_code_scanner),
                border: OutlineInputBorder(),
              ),
              onSubmitted: _onBarcodeScanned,
            ),
          ),
          Expanded(
            child: ListView.separated(
              itemCount: _scannedProducts.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final item = _scannedProducts[index];
                return ListTile(
                  leading: CircleAvatar(child: Text('${index + 1}')),
                  title: Text(item.name),
                  trailing: Text(
                    '${item.price} تومان',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                );
              },
            ),
          ),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.grey.shade900,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(20),
              ),
            ),
            child: Column(
              children: [
                Text(
                  'جمع کل: $_totalAmount تومان',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 15),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: (_scannedProducts.isEmpty || _isSaving)
                        ? null
                        : _submitPosOrder,
                    child: _isSaving
                        ? const CircularProgressIndicator()
                        : const Text(
                            'ثبت و پایان فاکتور',
                            style: TextStyle(fontSize: 16),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
