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
  final TextEditingController _searchController = TextEditingController();
  late final UpupaService _upupaService;

  bool _isLoading = true;
  String? _errorMessage;
  List<InvoiceRecordModel> _invoices = [];
  Map<String, ContactItem> _contactsById = {};
  final Set<String> _expandedIds = {};
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _upupaService = UpupaService();
    _loadData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _upupaService.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final results = await Future.wait([
        _upupaService.getInvoiceHistory(),
        _upupaService.getContacts(perPage: 200),
      ]);
      if (!mounted) return;
      final invoices = results[0] as List<InvoiceRecordModel>;
      final contacts = results[1] as List<ContactItem>;
      setState(() {
        _invoices = invoices;
        _contactsById = {for (final c in contacts) c.id: c};
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = '$e';
        _isLoading = false;
      });
    }
  }

  String _formatNum(num v) {
    if (v == v.roundToDouble()) return '${v.toInt()}';
    return v.toStringAsFixed(2);
  }

  String _contactName(String? customerId) {
    if (customerId == null || customerId.trim().isEmpty) return 'فروش عمومی';
    final c = _contactsById[customerId];
    if (c == null) return customerId;
    return (c.phones != null && c.phones!.isNotEmpty)
        ? '${c.name} · ${c.phones}'
        : c.name;
  }

  List<Map<String, dynamic>> _itemsOf(InvoiceRecordModel invoice) {
    dynamic raw;
    try {
      raw = (invoice as dynamic).items;
    } catch (_) {}
    if (raw == null) {
      try {
        final d = (invoice as dynamic).data;
        if (d is Map) raw = d['items'];
      } catch (_) {}
    }
    if (raw is! List) return const [];

    final out = <Map<String, dynamic>>[];
    for (final e in raw) {
      if (e is Map) {
        final m = Map<String, dynamic>.from(e);
        final name = (m['name'] ?? 'آیتم').toString();
        final qty = _numOr(m['quantity'] ?? m['qty'], 1);
        final price = _numOr(m['price'], 0);
        final lineTotal = _numOr(m['line_total'] ?? m['total'], qty * price);
        out.add({
          'name': name,
          'quantity': qty,
          'price': price,
          'line_total': lineTotal,
        });
      }
    }
    return out;
  }

  num _numOr(dynamic val, num fallback) {
    if (val is num) return val;
    if (val != null) {
      final parsed = num.tryParse(val.toString());
      if (parsed != null) return parsed;
    }
    return fallback;
  }

  String _invoiceKey(InvoiceRecordModel inv, int index) {
    try {
      final id = (inv as dynamic).id?.toString();
      if (id != null && id.isNotEmpty) return id;
    } catch (_) {}
    return '${inv.invoiceNumber ?? ''}_${inv.formattedDate}_$index';
  }

  void _toggleExpand(String key) {
    setState(() {
      if (_expandedIds.contains(key)) {
        _expandedIds.remove(key);
      } else {
        _expandedIds.add(key);
      }
    });
  }

  List<InvoiceRecordModel> get _filtered {
    final q = _searchQuery.trim().toLowerCase();
    if (q.isEmpty) return _invoices;
    return _invoices.where((inv) {
      final invNum = (inv.invoiceNumber ?? '').toLowerCase();
      final note = (inv.note ?? '').toLowerCase();
      final cust = _contactName(inv.customerId).toLowerCase();
      return invNum.contains(q) || note.contains(q) || cust.contains(q);
    }).toList();
  }

  num get _sumAmount {
    num total = 0;
    for (final inv in _filtered) {
      total += inv.totalAmount;
    }
    return total;
  }

  @override
  Widget build(BuildContext context) {
    final list = _filtered;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('تاریخچه فاکتورها'),
          centerTitle: true,
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh),
              tooltip: 'به‌روزرسانی',
              onPressed: _loadData,
            ),
          ],
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _errorMessage != null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('خطا: $_errorMessage', textAlign: TextAlign.center),
                      const SizedBox(height: 12),
                      ElevatedButton.icon(
                        onPressed: _loadData,
                        icon: const Icon(Icons.refresh),
                        label: const Text('تلاش مجدد'),
                      ),
                    ],
                  ),
                ),
              )
            : Column(
                children: [
                  Container(
                    margin: const EdgeInsets.fromLTRB(12, 12, 12, 6),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1A1E26),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            children: [
                              const Text(
                                'تعداد فاکتور',
                                style: TextStyle(
                                  color: Colors.white60,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${list.length}',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(width: 1, height: 34, color: Colors.white12),
                        Expanded(
                          child: Column(
                            children: [
                              const Text(
                                'جمع کل فروش',
                                style: TextStyle(
                                  color: Colors.white60,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${_formatNum(_sumAmount)} تومان',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.lightBlueAccent,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
                    child: TextField(
                      controller: _searchController,
                      decoration: InputDecoration(
                        hintText:
                            'جستجو با نام مخاطب، شماره فاکتور یا توضیح...',
                        prefixIcon: const Icon(Icons.search),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        isDense: true,
                        suffixIcon: _searchQuery.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() => _searchQuery = '');
                                },
                              )
                            : null,
                      ),
                      onChanged: (v) => setState(() => _searchQuery = v),
                    ),
                  ),
                  Expanded(
                    child: list.isEmpty
                        ? const Center(child: Text('فاکتوری یافت نشد.'))
                        : RefreshIndicator(
                            onRefresh: _loadData,
                            child: ListView.builder(
                              padding: const EdgeInsets.only(bottom: 16),
                              itemCount: list.length,
                              itemBuilder: (context, index) {
                                final inv = list[index];
                                final key = _invoiceKey(inv, index);
                                final expanded = _expandedIds.contains(key);
                                final items = _itemsOf(inv);
                                final customer = _contactName(inv.customerId);
                                final amount =
                                    '${_formatNum(inv.totalAmount)} تومان';

                                return Container(
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF161920),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: expanded
                                          ? Colors.lightBlueAccent.withValues(
                                              alpha: 0.5,
                                            )
                                          : Colors.white10,
                                    ),
                                  ),
                                  child: Material(
                                    color: Colors.transparent,
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(12),
                                      onTap: () => _toggleExpand(key),
                                      child: Padding(
                                        padding: const EdgeInsets.all(14),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.stretch,
                                          children: [
                                            Row(
                                              children: [
                                                Container(
                                                  padding: const EdgeInsets.all(
                                                    8,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: Colors.blueAccent
                                                        .withValues(
                                                          alpha: 0.15,
                                                        ),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          8,
                                                        ),
                                                  ),
                                                  child: const Icon(
                                                    Icons.receipt_long,
                                                    color:
                                                        Colors.lightBlueAccent,
                                                    size: 20,
                                                  ),
                                                ),
                                                const SizedBox(width: 12),
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      Text(
                                                        inv.invoiceNumber !=
                                                                null
                                                            ? '$amount · #${inv.invoiceNumber}'
                                                            : amount,
                                                        style: const TextStyle(
                                                          fontSize: 16,
                                                          fontWeight:
                                                              FontWeight.bold,
                                                        ),
                                                      ),
                                                      const SizedBox(height: 4),
                                                      Text(
                                                        '$customer · ${inv.formattedDate}',
                                                        style: TextStyle(
                                                          color: Colors
                                                              .grey
                                                              .shade400,
                                                          fontSize: 12,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                if (items.isNotEmpty)
                                                  Container(
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                          horizontal: 8,
                                                          vertical: 4,
                                                        ),
                                                    decoration: BoxDecoration(
                                                      color: Colors.white10,
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            8,
                                                          ),
                                                    ),
                                                    child: Text(
                                                      '${items.length} قلم',
                                                      style: const TextStyle(
                                                        fontSize: 12,
                                                      ),
                                                    ),
                                                  ),
                                                const SizedBox(width: 6),
                                                Icon(
                                                  expanded
                                                      ? Icons.expand_less
                                                      : Icons.expand_more,
                                                  color: Colors.grey.shade400,
                                                ),
                                              ],
                                            ),
                                            if (expanded) ...[
                                              const Divider(height: 20),
                                              if (inv.note != null &&
                                                  inv.note!.trim().isNotEmpty)
                                                Padding(
                                                  padding:
                                                      const EdgeInsets.only(
                                                        bottom: 8,
                                                      ),
                                                  child: Text(
                                                    'توضیح: ${inv.note!.trim()}',
                                                    style: TextStyle(
                                                      color:
                                                          Colors.grey.shade300,
                                                      fontSize: 13,
                                                    ),
                                                  ),
                                                ),
                                              if (items.isEmpty)
                                                Text(
                                                  'جزئیات اقلام ثبت نشده است.',
                                                  style: TextStyle(
                                                    color: Colors.grey.shade500,
                                                    fontSize: 13,
                                                  ),
                                                )
                                              else
                                                ...items.asMap().entries.map((
                                                  e,
                                                ) {
                                                  final idx = e.key + 1;
                                                  final it = e.value;
                                                  return Padding(
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                          vertical: 4,
                                                        ),
                                                    child: Row(
                                                      children: [
                                                        Text(
                                                          '$idx. ',
                                                          style: TextStyle(
                                                            color: Colors
                                                                .grey
                                                                .shade400,
                                                          ),
                                                        ),
                                                        Expanded(
                                                          child: Text(
                                                            it['name']
                                                                .toString(),
                                                            style:
                                                                const TextStyle(
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w500,
                                                                ),
                                                          ),
                                                        ),
                                                        Text(
                                                          '${_formatNum(it['quantity'] as num)} × ${_formatNum(it['price'] as num)}',
                                                          style: TextStyle(
                                                            color: Colors
                                                                .grey
                                                                .shade400,
                                                            fontSize: 13,
                                                          ),
                                                        ),
                                                        const SizedBox(
                                                          width: 12,
                                                        ),
                                                        Text(
                                                          '${_formatNum(it['line_total'] as num)} تومان',
                                                          style:
                                                              const TextStyle(
                                                                fontWeight:
                                                                    FontWeight
                                                                        .bold,
                                                              ),
                                                        ),
                                                      ],
                                                    ),
                                                  );
                                                }),
                                            ],
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                  ),
                ],
              ),
      ),
    );
  }
}
