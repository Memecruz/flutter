import 'package:flutter/material.dart';
import 'package:frozen_meat_pos/core/api/api_client.dart';
import 'package:frozen_meat_pos/shared/theme/app_theme.dart';

class ReceiptHistoryScreen extends StatefulWidget {
  const ReceiptHistoryScreen({super.key});

  @override
  State<ReceiptHistoryScreen> createState() => _ReceiptHistoryScreenState();
}

class _ReceiptHistoryScreenState extends State<ReceiptHistoryScreen> {
  List<dynamic> _receipts = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadReceipts();
  }

  Future<void> _loadReceipts() async {
    setState(() { _loading = true; });
    try {
      final response = await ApiClient().dio.get('/pos/receipts');
      setState(() { _receipts = response.data; });
    } catch (e) {
      setState(() { _receipts = []; });
    } finally {
      setState(() { _loading = false; });
    }
  }

  Future<void> _viewReceipt(int receiptId) async {
    try {
      final response = await ApiClient().dio.get('/pos/receipts/$receiptId/reprint');
      final receipt  = response.data;
      final payment  = receipt['payment'];
      final order    = payment['order'];
      final customer = payment['customer'];
      final items    = order?['items'] as List? ?? [];

      if (!mounted) return;
      _showReceiptDialog(receipt, payment, order, customer, items);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to load receipt.'),
          backgroundColor: AppTheme.danger,
        ),
      );
    }
  }

  void _showPrintPreview(
    BuildContext dialogContext,
    Map<String, dynamic> receipt,
    Map<String, dynamic> payment,
    Map<String, dynamic>? order,
    Map<String, dynamic> customer,
    List<dynamic> items,
  ) {
    final buffer = StringBuffer();
    buffer.writeln('================================');
    buffer.writeln('     FROZEN MEAT DELIVERY POS');
    buffer.writeln('================================');
    buffer.writeln('Receipt: ${receipt['receipt_number']}');
    buffer.writeln('Date: ${receipt['issued_at']?.toString().substring(0, 16)}');
    buffer.writeln('--------------------------------');
    buffer.writeln('Customer: ${customer['name']}');
    if (customer['address'] != null) {
      buffer.writeln('Address: ${customer['address']}');
    }
    buffer.writeln('--------------------------------');
    for (final item in items) {
      final product = item['product'];
      final weights = (item['weights'] as List).cast<num>();
      buffer.writeln(product['name']);
      buffer.writeln('  P${item['price_per_kg']}/kg x ${item['total_weight']}kg');
      buffer.writeln('  Packs: ${weights.map((w) => '${w}kg').join(', ')}');
      buffer.writeln('  Subtotal: P${double.parse(item['subtotal'].toString()).toStringAsFixed(2)}');
    }
    buffer.writeln('--------------------------------');
    buffer.writeln('Order Total: P${double.parse(order?['total_amount']?.toString() ?? '0').toStringAsFixed(2)}');
    buffer.writeln('Amount Paid: P${double.parse(payment['amount_paid']?.toString() ?? '0').toStringAsFixed(2)}');
    buffer.writeln('Balance Before: P${double.parse(payment['balance_before']?.toString() ?? '0').toStringAsFixed(2)}');
    buffer.writeln('Balance After: P${double.parse(payment['balance_after']?.toString() ?? '0').toStringAsFixed(2)}');
    buffer.writeln('Payment: ${payment['payment_method']?.toString().toUpperCase()}');
    buffer.writeln('================================');
    buffer.writeln('         Thank you!');
    buffer.writeln('================================');

    showDialog(
      context: dialogContext,
      builder: (_) => AlertDialog(
        title: const Text('Print Preview'),
        content: SingleChildScrollView(
          child: Text(
            buffer.toString(),
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
          ElevatedButton.icon(
            icon: const Icon(Icons.print),
            label: const Text('Print'),
            onPressed: () {
              Navigator.pop(dialogContext);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Sending to printer...'),
                  backgroundColor: AppTheme.success,
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  void _showReceiptDialog(
    Map<String, dynamic> receipt,
    Map<String, dynamic> payment,
    Map<String, dynamic>? order,
    Map<String, dynamic> customer,
    List<dynamic> items,
  ) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Receipt',
                style: TextStyle(fontWeight: FontWeight.bold)),
            Text(
              receipt['receipt_number'] ?? '',
              style: const TextStyle(fontSize: 11, color: AppTheme.textGrey),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(customer['name'],
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 16)),
              if (customer['address'] != null)
                Text(customer['address'],
                    style: const TextStyle(
                        fontSize: 12, color: AppTheme.textGrey)),
              const Divider(),
              if (items.isNotEmpty) ...[
                const Text('Items',
                    style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                ...items.map((item) {
                  final product = item['product'];
                  final weights = (item['weights'] as List).cast<num>();
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(product['name'],
                            style: const TextStyle(
                                fontWeight: FontWeight.w600)),
                        Text(
                          '\u20B1${item['price_per_kg']}/kg x ${item['total_weight']}kg',
                          style: const TextStyle(
                              fontSize: 12, color: AppTheme.textGrey),
                        ),
                        Text(
                          'Packs: ${weights.map((w) => '${w}kg').join(', ')}',
                          style: const TextStyle(fontSize: 12),
                        ),
                        Align(
                          alignment: Alignment.centerRight,
                          child: Text(
                            '\u20B1${double.parse(item['subtotal'].toString()).toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppTheme.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
                const Divider(),
              ],
              _ReceiptRow(
                label: 'Order Total',
                value: '\u20B1${double.parse(order?['total_amount']?.toString() ?? '0').toStringAsFixed(2)}',
              ),
              _ReceiptRow(
                label: 'Amount Paid',
                value: '\u20B1${double.parse(payment['amount_paid']?.toString() ?? '0').toStringAsFixed(2)}',
                valueColor: AppTheme.success,
                bold: true,
              ),
              _ReceiptRow(
                label: 'Balance Before',
                value: '\u20B1${double.parse(payment['balance_before']?.toString() ?? '0').toStringAsFixed(2)}',
              ),
              _ReceiptRow(
                label: 'Balance After',
                value: '\u20B1${double.parse(payment['balance_after']?.toString() ?? '0').toStringAsFixed(2)}',
                valueColor: double.parse(
                              payment['balance_after']?.toString() ?? '0') > 0
                    ? AppTheme.danger
                    : AppTheme.success,
                bold: true,
              ),
              const Divider(),
              _ReceiptRow(
                label: 'Payment Method',
                value: payment['payment_method']?.toString().toUpperCase() ?? '',
              ),
              _ReceiptRow(
                label: 'Issued At',
                value: receipt['issued_at']?.toString().substring(0, 16) ?? '',
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
          ElevatedButton.icon(
            icon: const Icon(Icons.print),
            label: const Text('Print'),
            onPressed: () => _showPrintPreview(
              dialogContext,
              receipt,
              payment,
              order,
              customer,
              items,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Receipt History'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadReceipts,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _receipts.isEmpty
              ? const Center(child: Text('No receipts yet.'))
              : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: _receipts.length,
                  itemBuilder: (context, index) {
                    final receipt  = _receipts[index];
                    final payment  = receipt['payment'];
                    final customer = payment?['customer'];

                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: InkWell(
                        onTap: () => _viewReceipt(receipt['id']),
                        borderRadius: BorderRadius.circular(10),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            children: [
                              const CircleAvatar(
                                backgroundColor: AppTheme.primary,
                                child: Icon(Icons.receipt, color: Colors.white),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      customer?['name'] ?? 'Customer',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold),
                                    ),
                                    Text(
                                      receipt['receipt_number'] ?? '',
                                      style: const TextStyle(
                                          fontSize: 11,
                                          color: AppTheme.textGrey),
                                    ),
                                    Text(
                                      receipt['issued_at']
                                              ?.toString()
                                              .substring(0, 16) ??
                                          '',
                                      style: const TextStyle(fontSize: 11),
                                    ),
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    '\u20B1${double.parse(payment?['amount_paid']?.toString() ?? '0').toStringAsFixed(2)}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: AppTheme.success,
                                    ),
                                  ),
                                  const Text('View',
                                      style: TextStyle(
                                          fontSize: 11,
                                          color: AppTheme.primary)),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}

class _ReceiptRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  final bool bold;

  const _ReceiptRow({
    required this.label,
    required this.value,
    this.valueColor,
    this.bold = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: bold ? FontWeight.bold : FontWeight.normal)),
          Text(value,
              style: TextStyle(
                fontSize: 13,
                fontWeight: bold ? FontWeight.bold : FontWeight.normal,
                color: valueColor,
              )),
        ],
      ),
    );
  }
}