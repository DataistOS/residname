// lib/main_screen.dart
import 'package:flutter/material.dart';
import 'models/product_model.dart';
import 'screens/history_screen.dart';
import 'services/upupa_service.dart';

class _InvoiceLineItem {
  final Product product;
  int quantity;

  _InvoiceLineItem({required this.product, this.quantity = 1});

  num get lineTotal => product.price * quantity;
}

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  final TextEditingController _searchOrBarcodeController =
      TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  final TextEditingController _contactSearchController =
      TextEditingController();
  late final UpupaService _upupaService;

  final List<_InvoiceLineItem> _invoiceItems = [];
  List<Product> _allProducts = [];
  List<Product> _filteredProducts = [];
  bool _isLoadingProducts = false;

  List<ContactItem> _allContacts = [];
  List<ContactItem> _filteredContacts = [];
  ContactItem? _selectedContact;
  bool _isLoadingContacts = false;

  int _pendingQuantity = 1;
  bool _isSaving = false;

  num get _totalAmount {
    num sum = 0;
    for (final item in _invoiceItems) {
      sum += item.lineTotal;
    }
    return sum;
  }

  @override
  void initState() {
    super.initState();
    _upupaService = UpupaService();
    _loadInitialData();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _searchFocusNode.requestFocus(),
    );
  }

  @override
  void dispose() {
    _searchOrBarcodeController.dispose();
    _searchFocusNode.dispose();
    _contactSearchController.dispose();
    _upupaService.dispose();
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    await Future.wait([_loadContacts(), _loadProducts()]);
  }

  void _applyContactFilter(String query) {
    final q = query.trim().toLowerCase();
    final List<ContactItem> matches = q.isEmpty
        ? List<ContactItem>.from(_allContacts)
        : _allContacts.where((c) {
            final nameMatch = c.name.toLowerCase().contains(q);
            final phoneMatch = (c.phones ?? '').toLowerCase().contains(q);
            return nameMatch || phoneMatch;
          }).toList();

    if (_selectedContact != null &&
        !matches.any((c) => c.id == _selectedContact!.id)) {
      matches.insert(0, _selectedContact!);
    }

    _filteredContacts = matches;
  }

  void _onContactSearchChanged(String value) {
    setState(() {
      _applyContactFilter(value);
      if (value.trim().isNotEmpty && _filteredContacts.length == 1) {
        _selectedContact = _filteredContacts.first;
      }
    });
  }

  Future<void> _loadContacts() async {
    setState(() => _isLoadingContacts = true);
    try {
      final items = await _upupaService.getContacts();
      if (!mounted) return;
      setState(() {
        _allContacts = items;
        if (_selectedContact != null) {
          final match = items.where((c) => c.id == _selectedContact!.id);
          _selectedContact = match.isNotEmpty ? match.first : null;
        }
        _applyContactFilter(_contactSearchController.text);
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('خطا در بارگذاری مخاطبین: $e'),
          backgroundColor: Colors.orange,
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoadingContacts = false);
    }
  }

  Future<void> _loadProducts() async {
    setState(() => _isLoadingProducts = true);
    try {
      final items = await _upupaService.getProducts(
        onlyActive: false,
        perPage: 200,
      );
      if (!mounted) return;
      setState(() {
        _allProducts = items;
        _applyProductFilter(_searchOrBarcodeController.text);
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('خطا در بارگذاری محصولات: $e'),
          backgroundColor: Colors.orange,
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoadingProducts = false);
    }
  }

  void _applyProductFilter(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) {
      _filteredProducts = List<Product>.from(_allProducts);
      return;
    }

    _filteredProducts = _allProducts.where((p) {
      final nameMatch = p.name.toLowerCase().contains(q);
      final barcodeMatch = p.barcode.toLowerCase().contains(q);
      return nameMatch || barcodeMatch;
    }).toList();
  }

  void _onSearchChanged(String value) {
    setState(() {
      _applyProductFilter(value);
    });
  }

  void _addProduct(Product product, {int? quantity}) {
    final qtyToAdd = (quantity ?? _pendingQuantity).clamp(1, 9999);
    setState(() {
      final existingIndex = _invoiceItems.indexWhere(
        (item) => item.product.id == product.id,
      );
      if (existingIndex != -1) {
        _invoiceItems[existingIndex].quantity += qtyToAdd;
      } else {
        _invoiceItems.add(
          _InvoiceLineItem(product: product, quantity: qtyToAdd),
        );
      }
      _pendingQuantity = 1;
      _searchOrBarcodeController.clear();
      _applyProductFilter('');
    });
    _searchFocusNode.requestFocus();
  }

  void _changeItemQuantity(int index, int delta) {
    if (index < 0 || index >= _invoiceItems.length) return;
    setState(() {
      final nextQty = _invoiceItems[index].quantity + delta;
      if (nextQty <= 0) {
        _invoiceItems.removeAt(index);
      } else {
        _invoiceItems[index].quantity = nextQty;
      }
    });
  }

  void _removeInvoiceItem(int index) {
    if (index < 0 || index >= _invoiceItems.length) return;
    setState(() {
      _invoiceItems.removeAt(index);
    });
  }

  Future<void> _onSearchOrBarcodeSubmitted(String value) async {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return;

    final exactBarcode = _allProducts.where(
      (p) => p.barcode.trim().toLowerCase() == trimmed.toLowerCase(),
    );
    if (exactBarcode.isNotEmpty) {
      _addProduct(exactBarcode.first);
      return;
    }

    if (_filteredProducts.length == 1) {
      _addProduct(_filteredProducts.first);
      return;
    }

    final fetched = await _upupaService.getProductByBarcode(trimmed);
    if (fetched != null) {
      _addProduct(fetched);
      return;
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('محصولی با این نام یا بارکد یافت نشد!'),
        backgroundColor: Colors.red,
      ),
    );
    _searchFocusNode.requestFocus();
  }

  Future<void> _submitInvoice() async {
    if (_invoiceItems.isEmpty) return;
    setState(() => _isSaving = true);
    try {
      final itemsJson = _invoiceItems
          .map(
            (item) => {
              'id': item.product.id,
              'name': item.product.name,
              'price': item.product.price,
              'quantity': item.quantity,
              'line_total': item.lineTotal,
            },
          )
          .toList();

      await _upupaService.createInvoice(
        items: itemsJson,
        totalAmount: _totalAmount,
        contact: _selectedContact,
      );

      if (mounted) {
        setState(() {
          _invoiceItems.clear();
          _pendingQuantity = 1;
          _selectedContact = null;
          _contactSearchController.clear();
          _applyContactFilter('');
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('فاکتور با موفقیت در residname ثبت شد!'),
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
    final hasProductQuery = _searchOrBarcodeController.text.trim().isNotEmpty;
    final hasContactQuery = _contactSearchController.text.trim().isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: const Text('ثبت فاکتور'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'به‌روزرسانی محصولات و مخاطبین',
            onPressed: _loadInitialData,
          ),
          IconButton(
            icon: const Icon(Icons.history),
            tooltip: 'تاریخچه فاکتورها',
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
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(
              children: [
                Expanded(
                  flex: 5,
                  child: TextField(
                    controller: _contactSearchController,
                    decoration: InputDecoration(
                      labelText: 'جستجوی مخاطب (نام یا شماره)...',
                      prefixIcon: const Icon(Icons.person_search),
                      border: const OutlineInputBorder(),
                      isDense: true,
                      suffixIcon: hasContactQuery
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                _contactSearchController.clear();
                                _onContactSearchChanged('');
                              },
                            )
                          : null,
                    ),
                    onChanged: _onContactSearchChanged,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 6,
                  child: DropdownButtonFormField<ContactItem?>(
                    isExpanded: true,
                    value: _selectedContact,
                    decoration: InputDecoration(
                      labelText: 'مخاطب دفترچه',
                      prefixIcon: const Icon(Icons.person_outline),
                      border: const OutlineInputBorder(),
                      isDense: true,
                      suffixIcon: _isLoadingContacts
                          ? const Padding(
                              padding: EdgeInsets.all(10),
                              child: SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                            )
                          : IconButton(
                              icon: const Icon(Icons.refresh),
                              onPressed: _loadContacts,
                            ),
                    ),
                    items: [
                      const DropdownMenuItem<ContactItem?>(
                        value: null,
                        child: Text('بدون مخاطب خاص'),
                      ),
                      ..._filteredContacts.map(
                        (c) => DropdownMenuItem<ContactItem?>(
                          value: c,
                          child: Text(
                            c.phones != null
                                ? '${c.name} (${c.phones})'
                                : c.name,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                    onChanged: (val) => setState(() => _selectedContact = val),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchOrBarcodeController,
                    focusNode: _searchFocusNode,
                    decoration: InputDecoration(
                      labelText: 'جستجوی نام یا اسکن بارکد...',
                      prefixIcon: const Icon(Icons.search),
                      border: const OutlineInputBorder(),
                      suffixIcon: hasProductQuery
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                _searchOrBarcodeController.clear();
                                _onSearchChanged('');
                                _searchFocusNode.requestFocus();
                              },
                            )
                          : const Icon(Icons.qr_code_scanner),
                    ),
                    onChanged: _onSearchChanged,
                    onSubmitted: _onSearchOrBarcodeSubmitted,
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  height: 56,
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.shade700),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.remove),
                        tooltip: 'کاهش تعداد افزودن',
                        onPressed: _pendingQuantity > 1
                            ? () => setState(() => _pendingQuantity--)
                            : null,
                      ),
                      Text(
                        '$_pendingQuantity',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.add),
                        tooltip: 'افزایش تعداد افزودن',
                        onPressed: () => setState(() => _pendingQuantity++),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (_isLoadingProducts)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: LinearProgressIndicator(),
            )
          else
            Container(
              constraints: const BoxConstraints(maxHeight: 165),
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.grey.shade900,
                border: Border.all(color: Colors.grey.shade800),
                borderRadius: BorderRadius.circular(8),
              ),
              child: _filteredProducts.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.all(14),
                      child: Center(
                        child: Text('محصولی مطابق جستجو/بارکد یافت نشد.'),
                      ),
                    )
                  : ListView.separated(
                      shrinkWrap: true,
                      itemCount: _filteredProducts.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final p = _filteredProducts[index];
                        final barcodeInfo = p.barcode.isNotEmpty
                            ? 'بارکد: ${p.barcode}'
                            : 'بدون بارکد';
                        return ListTile(
                          dense: true,
                          title: Text(p.name),
                          subtitle: Text('$barcodeInfo · موجودی: ${p.stock}'),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '${p.price} تومان',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(width: 8),
                              const Icon(Icons.add_circle_outline),
                            ],
                          ),
                          onTap: () => _addProduct(p),
                        );
                      },
                    ),
            ),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Align(
              alignment: Alignment.centerRight,
              child: Text(
                'اقلام فاکتور',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
              ),
            ),
          ),
          Expanded(
            child: _invoiceItems.isEmpty
                ? const Center(
                    child: Text('هنوز محصولی به فاکتور اضافه نشده است.'),
                  )
                : ListView.separated(
                    itemCount: _invoiceItems.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final item = _invoiceItems[index];
                      return ListTile(
                        leading: CircleAvatar(child: Text('${index + 1}')),
                        title: Text(item.product.name),
                        subtitle: Text(
                          'فی: ${item.product.price} تومان · جمع قلم: ${item.lineTotal} تومان',
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.remove_circle_outline),
                              tooltip: 'کم کردن تعداد',
                              onPressed: () => _changeItemQuantity(index, -1),
                            ),
                            Text(
                              '${item.quantity}',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.add_circle_outline),
                              tooltip: 'زیاد کردن تعداد',
                              onPressed: () => _changeItemQuantity(index, 1),
                            ),
                            IconButton(
                              icon: const Icon(
                                Icons.delete_outline,
                                color: Colors.redAccent,
                              ),
                              tooltip: 'حذف آیتم',
                              onPressed: () => _removeInvoiceItem(index),
                            ),
                          ],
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
                if (_selectedContact != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text('مخاطب: ${_selectedContact!.name}'),
                  ),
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
                    onPressed: (_invoiceItems.isEmpty || _isSaving)
                        ? null
                        : _submitInvoice,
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
