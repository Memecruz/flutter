import 'package:flutter/material.dart';
import 'package:frozen_meat_pos/core/api/api_client.dart';
import 'package:frozen_meat_pos/core/services/session_service.dart';
import 'package:frozen_meat_pos/shared/theme/app_theme.dart';
import 'package:frozen_meat_pos/features/auth/login_screen.dart';

class DailySummaryScreen extends StatefulWidget {
  final Map<String, dynamic> shiftSummary;

  const DailySummaryScreen({super.key, required this.shiftSummary});

  @override
  State<DailySummaryScreen> createState() => _DailySummaryScreenState();
}

class _DailySummaryScreenState extends State<DailySummaryScreen> {
  List<dynamic> _orders = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadOrders();
  }

  Future<void> _loadOrders() async {
    setState(() { _loading = true; });
    try {
      final response = await ApiClient().dio.get('/pos/route/today');
      final orders = response.data['orders'] as List? ?? [];
      setState(() { _orders = orders; });
    } catch (e) {
      setState(() { _orders = []; });
    } finally {
      setState(() { _loading = false; });
    }
  }

  Future<void> _logout() async {
    try { await ApiClient().dio.post('/logout'); } catch (_) {}
    await ApiClient().clearToken();
    await SessionService().clear();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  String _fmt(dynamic value) {
    final d = double.tryParse(value?.toString() ?? '0') ?? 0;
    return d.toStringAsFixed(2);
  }

  void _printCustomerSummary(Map<String, dynamic> order) {
    final customer = order['customer'];
    final items    = order['items'] as List? ?? [];
    final total    = double.parse(order['total_amount']?.toString() ?? '0');

    final buffer = StringBuffer();
    buffer.writeln('================================');
    buffer.writeln('     FROZEN MEAT DELIVERY POS');
    buffer.writeln('================================');
    buffer.writeln('Customer: ${customer?['name']}');
    if (customer?['address'] != null) {
      buffer.writeln('Address: ${customer?['address']}');
    }
    buffer.writeln('Status: ${order['status'].toString().toUpperCase()}');
    buffer.writeln('--------------------------------');
    for (final item in items) {
      final product = item['product'];
      final weights = (item['weights'] as List).cast<num>();
      buffer.writeln(product['name']);
      buffer.writeln('  \u20B1${item['price_per_kg']}/kg x ${item['total_weight']}kg');
      buffer.writeln('  Packs: ${weights.map((w) => '${w}kg').join(', ')}');
      buffer.writeln('  Subtotal: \u20B1${double.parse(item['subtotal'].toString()).toStringAsFixed(2)}');
    }
    buffer.writeln('--------------------------------');
    buffer.writeln('Order Total: \u20B1${total.toStringAsFixed(2)}');
    buffer.writeln('================================');
    buffer.writeln('         Thank you!');
    buffer.writeln('================================');

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(customer?['name'] ?? 'Receipt'),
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

  @override
  Widget build(BuildContext context) {
    final summary = widget.shiftSummary;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Daily Summary'),
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: _logout,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Shift summary card
            Card(
              color: AppTheme.success.withOpacity(0.05),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    const Icon(Icons.check_circle,
                        color: AppTheme.success, size: 48),
                    const SizedBox(height: 8),
                    const Text(
                      'Shift Complete',
                      style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.success),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _StatItem(
                          label: 'Orders',
                          value: '${summary['total_orders'] ?? 0}',
                        ),
                        _StatItem(
                          label: 'Total Sales',
                          value: '\u20B1${_fmt(summary['total_sales'])}',
                          valueColor: AppTheme.primary,
                        ),
                        _StatItem(
                          label: 'Collected',
                          value: '\u20B1${_fmt(summary['total_collected'])}',
                          valueColor: AppTheme.success,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Breakdown
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Breakdown',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 16)),
                    const Divider(),
                    _RowItem(
                      label: 'Cash',
                      value: '\u20B1${_fmt(summary['total_cash'])}',
                    ),
                    _RowItem(
                      label: 'GCash',
                      value: '\u20B1${_fmt(summary['total_gcash'])}',
                    ),
                    _RowItem(
                      label: 'Same Day Pending',
                      value: '\u20B1${_fmt(summary['same_day_pending'])}',
                      valueColor: AppTheme.warning,
                    ),
                    _RowItem(
                      label: 'Consignment',
                      value: '\u20B1${_fmt(summary['consignment_added'])}',
                      valueColor: AppTheme.warning,
                    ),
                    _RowItem(
                      label: 'Utang Added',
                      value: '\u20B1${_fmt(summary['utang_added'])}',
                      valueColor: AppTheme.danger,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Order list
            const Text('Delivered Orders',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 8),

            if (_loading)
              const Center(child: CircularProgressIndicator())
            else if (_orders.isEmpty)
              const Text('No orders found.',
                  style: TextStyle(color: AppTheme.textGrey))
            else
              ..._orders.map((order) {
                final customer = order['customer'];
                final total    = double.parse(
                    order['total_amount']?.toString() ?? '0');
                final items    = order['items'] as List? ?? [];

                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ExpansionTile(
                    leading: CircleAvatar(
                      backgroundColor: order['status'] == 'paid'
                          ? AppTheme.success.withOpacity(0.1)
                          : AppTheme.warning.withOpacity(0.1),
                      child: Icon(
                        order['status'] == 'paid'
                            ? Icons.check_circle
                            : Icons.local_shipping,
                        color: order['status'] == 'paid'
                            ? AppTheme.success
                            : AppTheme.warning,
                      ),
                    ),
                    title: Text(
                      customer?['name'] ?? 'Customer',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      order['status'].toString().toUpperCase(),
                      style: TextStyle(
                        fontSize: 11,
                        color: order['status'] == 'paid'
                            ? AppTheme.success
                            : AppTheme.warning,
                      ),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '\u20B1${total.toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppTheme.primary,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.print,
                              color: AppTheme.primary),
                          onPressed: () => _printCustomerSummary(order),
                        ),
                      ],
                    ),
                    children: [
                      ...items.map((item) {
                        final product = item['product'];
                        final weights =
                            (item['weights'] as List).cast<num>();
                        return Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 4),
                          child: Row(
                            mainAxisAlignment:
                                MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(product['name'],
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w600)),
                                    Text(
                                      '\u20B1${item['price_per_kg']}/kg x ${item['total_weight']}kg',
                                      style: const TextStyle(
                                          fontSize: 12,
                                          color: AppTheme.textGrey),
                                    ),
                                    Text(
                                      'Packs: ${weights.map((w) => '${w}kg').join(', ')}',
                                      style:
                                          const TextStyle(fontSize: 12),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                '\u20B1${double.parse(item['subtotal'].toString()).toStringAsFixed(2)}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.primary,
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                      const SizedBox(height: 8),
                    ],
                  ),
                );
              }),

            const SizedBox(height: 24),
            OutlinedButton.icon(
              icon: const Icon(Icons.logout),
              label: const Text('Logout'),
              onPressed: _logout,
            ),
          ],
        ),
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _StatItem({
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(label,
            style: const TextStyle(
                fontSize: 11, color: AppTheme.textGrey)),
        const SizedBox(height: 4),
        Text(value,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14,
              color: valueColor ?? AppTheme.textDark,
            )),
      ],
    );
  }
}

class _RowItem extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _RowItem({
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(value,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: valueColor,
              )),
        ],
      ),
    );
  }
}