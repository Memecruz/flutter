import 'package:flutter/material.dart';
import 'package:frozen_meat_pos/core/api/api_client.dart';
import 'package:frozen_meat_pos/shared/theme/app_theme.dart';
import 'package:frozen_meat_pos/features/pos/payment/payment_screen.dart';

class OrderScreen extends StatefulWidget {
  final Map<String, dynamic> order;
  final Map<String, dynamic> customer;

  const OrderScreen({
    super.key,
    required this.order,
    required this.customer,
  });

  @override
  State<OrderScreen> createState() => _OrderScreenState();
}

class _OrderScreenState extends State<OrderScreen> {
  Map<String, dynamic>? _order;
  List<dynamic> _prices = [];
  bool _loading = true;
  bool _saving = false;
  double _paidAmount = 0.0;

  @override
  void initState() {
    super.initState();
    _loadOrder();
  }

  Future<void> _loadOrder() async {
    setState(() { _loading = true; });
    try {
      final response = await ApiClient().dio.get('/pos/orders/${widget.order['id']}');
      setState(() {
        _order      = response.data['order'];
        _prices     = response.data['prices'];
        _paidAmount = double.tryParse(response.data['paid_amount']?.toString() ?? '0') ?? 0;
      });
    } catch (e) {
      _showError('Failed to load order.');
    } finally {
      setState(() { _loading = false; });
    }
  }

  Future<void> _addOrUpdateItem(int productId, List<double> weights) async {
    setState(() { _saving = true; });
    try {
      await ApiClient().dio.post('/pos/orders/${_order!['id']}/items', data: {
        'product_id': productId,
        'weights': weights,
      });
      await _loadOrder();
    } catch (e) {
      _showError('Failed to save item.');
    } finally {
      setState(() { _saving = false; });
    }
  }

  Future<void> _deleteItem(int itemId) async {
    setState(() { _saving = true; });
    try {
      await ApiClient().dio.delete('/pos/orders/${_order!['id']}/items/$itemId');
      await _loadOrder();
    } catch (e) {
      _showError('Failed to delete item.');
    } finally {
      setState(() { _saving = false; });
    }
  }

  Future<void> _deliver() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Confirm Delivery'),
        content: const Text('Print receipt and mark as Delivered?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() { _saving = true; });
    try {
      final response = await ApiClient().dio.patch('/pos/orders/${_order!['id']}/deliver');
      setState(() { _order = response.data; });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Order marked as Delivered!'),
          backgroundColor: AppTheme.success,
        ),
      );

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => PaymentScreen(
            order: _order!,
            customer: widget.customer,
          ),
        ),
      );
    } catch (e) {
      _showError('Failed to deliver order.');
    } finally {
      setState(() { _saving = false; });
    }
  }

  void _showAddItemDialog(Map<String, dynamic> price) {
    final product     = price['product'];
    final controllers = <TextEditingController>[TextEditingController()];

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(product['name']),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '\u20B1${price['price_per_kg']}/kg',
                  style: const TextStyle(color: AppTheme.textGrey),
                ),
                const SizedBox(height: 16),
                ...controllers.asMap().entries.map((entry) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: TextField(
                    controller: entry.value,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: 'Pack ${entry.key + 1} (kg)',
                      suffixText: 'kg',
                    ),
                  ),
                )),
                TextButton.icon(
                  icon: const Icon(Icons.add),
                  label: const Text('Add Pack'),
                  onPressed: () {
                    setDialogState(() {
                      controllers.add(TextEditingController());
                    });
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                final weights = controllers
                    .map((c) => double.tryParse(c.text) ?? 0.0)
                    .where((w) => w > 0)
                    .toList();
                if (weights.isEmpty) return;
                Navigator.pop(context);
                _addOrUpdateItem(product['id'], weights);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AppTheme.danger),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isLocked = _order?['status'] != 'draft';
    final isPaid   = _order?['status'] == 'paid';
    final items    = (_order?['items'] as List?) ?? [];
    final total    = double.tryParse(_order?['total_amount']?.toString() ?? '0') ?? 0;
    final balance  = double.tryParse(widget.customer['balance']?.toString() ?? '0') ?? 0;
    final totalDue = isPaid ? 0.0 : total + balance;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.customer['name']),
            Text(
              _order?['status']?.toString().toUpperCase() ?? '',
              style: const TextStyle(fontSize: 12, color: Colors.white70),
            ),
          ],
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Summary bar
                Container(
                  padding: const EdgeInsets.all(16),
                  color: AppTheme.primary.withOpacity(0.05),
                  child: Row(
                    children: [
                      Expanded(
                        child: _SummaryItem(
                          label: 'Order Total',
                          value: '\u20B1${total.toStringAsFixed(2)}',
                        ),
                      ),
                      if (isPaid) ...[
                        Expanded(
                          child: _SummaryItem(
                            label: 'Paid Amount',
                            value: '\u20B1${_paidAmount.toStringAsFixed(2)}',
                            valueColor: AppTheme.success,
                          ),
                        ),
                        Expanded(
                          child: _SummaryItem(
                            label: 'Balance',
                            value: '\u20B1${balance.toStringAsFixed(2)}',
                            valueColor: balance > 0
                                ? AppTheme.danger
                                : AppTheme.success,
                          ),
                        ),
                      ] else ...[
                        Expanded(
                          child: _SummaryItem(
                            label: 'Balance',
                            value: '\u20B1${balance.toStringAsFixed(2)}',
                            valueColor: balance > 0
                                ? AppTheme.danger
                                : AppTheme.success,
                          ),
                        ),
                        Expanded(
                          child: _SummaryItem(
                            label: 'Total Due',
                            value: '\u20B1${totalDue.toStringAsFixed(2)}',
                            valueColor: AppTheme.primary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                // Order items
                Expanded(
                  child: items.isEmpty
                      ? const Center(child: Text('No items yet. Add products below.'))
                      : ListView.builder(
                          padding: const EdgeInsets.all(12),
                          itemCount: items.length,
                          itemBuilder: (context, index) {
                            final item    = items[index];
                            final product = item['product'];
                            final weights = (item['weights'] as List).cast<num>();

                            return Card(
                              margin: const EdgeInsets.only(bottom: 8),
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          product['name'],
                                          style: const TextStyle(
                                              fontWeight: FontWeight.bold),
                                        ),
                                        if (!isLocked && item['created_by'] == 'driver')
                                          IconButton(
                                            icon: const Icon(Icons.delete_outline,
                                                color: AppTheme.danger),
                                            onPressed: () => _deleteItem(item['id']),
                                          ),
                                      ],
                                    ),
                                    Text(
                                      '\u20B1${item['price_per_kg']}/kg \u00D7 ${item['total_weight']}kg',
                                      style: const TextStyle(
                                          color: AppTheme.textGrey, fontSize: 12),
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
                                          fontSize: 16,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),

                // Add product buttons
                if (!isLocked) ...[
                  const Divider(height: 1),
                  Container(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Add Product',
                            style: TextStyle(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: _prices.map((price) {
                            final product = price['product'];
                            return ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                minimumSize: Size.zero,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 8),
                              ),
                              onPressed: _saving
                                  ? null
                                  : () => _showAddItemDialog(price),
                              child: Text(product['name']),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                ],

                // Deliver button
                if (!isLocked && items.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: ElevatedButton.icon(
                      icon: _saving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                  color: Colors.white, strokeWidth: 2))
                          : const Icon(Icons.local_shipping),
                      label: const Text('Print Receipt & Deliver'),
                      style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.success),
                      onPressed: _saving ? null : _deliver,
                    ),
                  ),

                // Collect payment button
                if (isLocked && _order?['status'] == 'delivered')
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.payment),
                      label: const Text('Collect Payment'),
                      onPressed: () {
                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(
                            builder: (_) => PaymentScreen(
                              order: _order!,
                              customer: widget.customer,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
    );
  }
}

class _SummaryItem extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _SummaryItem({
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(label,
            style: const TextStyle(fontSize: 11, color: AppTheme.textGrey),
            textAlign: TextAlign.center),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 13,
            color: valueColor ?? AppTheme.textDark,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}