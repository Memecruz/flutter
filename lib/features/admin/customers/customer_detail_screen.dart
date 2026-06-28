import 'package:flutter/material.dart';
import 'package:frozen_meat_pos/core/api/api_client.dart';
import 'package:frozen_meat_pos/shared/theme/app_theme.dart';
import 'add_customer_screen.dart';

class CustomerDetailScreen extends StatefulWidget {
  final Map<String, dynamic> customer;

  const CustomerDetailScreen({super.key, required this.customer});

  @override
  State<CustomerDetailScreen> createState() => _CustomerDetailScreenState();
}

class _CustomerDetailScreenState extends State<CustomerDetailScreen> {
  Map<String, dynamic>? _detail;
  bool _loading = true;
  bool _paying = false;

  @override
  void initState() {
    super.initState();
    _loadDetail();
  }

  Future<void> _loadDetail() async {
    setState(() { _loading = true; });
    try {
      final response = await ApiClient().dio
          .get('/admin/customers/${widget.customer['id']}');
      setState(() { _detail = response.data; });
    } catch (e) {
      // ignore
    } finally {
      setState(() { _loading = false; });
    }
  }

  Future<void> _recordPayment() async {
    final amountController = TextEditingController();
    String method = 'cash';
    final notesController = TextEditingController();

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Record Payment'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Current Balance: \u20B1${double.parse(_detail?['balance']?.toString() ?? '0').toStringAsFixed(2)}',
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, color: AppTheme.danger),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: amountController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Amount Paid',
                    prefixText: '\u20B1 ',
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: method,
                  decoration: const InputDecoration(labelText: 'Payment Method'),
                  items: const [
                    DropdownMenuItem(value: 'cash', child: Text('Cash')),
                    DropdownMenuItem(value: 'gcash', child: Text('GCash')),
                    DropdownMenuItem(value: 'utang', child: Text('Utang')),
                    DropdownMenuItem(value: 'consignment', child: Text('Consignment')),
                    DropdownMenuItem(value: 'partial', child: Text('Partial')),
                  ],
                  onChanged: (val) => setDialogState(() => method = val!),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: notesController,
                  decoration: const InputDecoration(labelText: 'Notes (optional)'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Record'),
            ),
          ],
        ),
      ),
    );

    if (confirm != true) return;
    if (amountController.text.trim().isEmpty) return;

    setState(() { _paying = true; });
    try {
      await ApiClient().dio.post(
        '/admin/customers/${widget.customer['id']}/payment',
        data: {
          'amount_paid':    double.parse(amountController.text.trim()),
          'payment_method': method,
          'notes':          notesController.text.trim(),
        },
      );
      await _loadDetail();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Payment recorded successfully.'),
          backgroundColor: AppTheme.success,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to record payment.'),
          backgroundColor: AppTheme.danger,
        ),
      );
    } finally {
      setState(() { _paying = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final balance = double.parse(
        _detail?['balance']?.toString() ??
        widget.customer['balance']?.toString() ?? '0');

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.customer['name']),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) =>
                    AddCustomerScreen(customer: widget.customer),
              ),
            ).then((_) => _loadDetail()),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Customer info card
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          CircleAvatar(
                            radius: 32,
                            backgroundColor: AppTheme.primary.withOpacity(0.1),
                            child: Text(
                              widget.customer['name'][0].toUpperCase(),
                              style: const TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.primary,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            widget.customer['name'],
                            style: const TextStyle(
                                fontSize: 20, fontWeight: FontWeight.bold),
                          ),
                          if (widget.customer['phone'] != null)
                            Text(widget.customer['phone'],
                                style: const TextStyle(
                                    color: AppTheme.textGrey)),
                          if (widget.customer['address'] != null)
                            Text(widget.customer['address'],
                                style: const TextStyle(
                                    color: AppTheme.textGrey)),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 8),
                            decoration: BoxDecoration(
                              color: balance > 0
                                  ? AppTheme.danger.withOpacity(0.1)
                                  : AppTheme.success.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              'Balance: \u20B1${balance.toStringAsFixed(2)}',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: balance > 0
                                    ? AppTheme.danger
                                    : AppTheme.success,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Record payment button
                  if (balance > 0)
                    ElevatedButton.icon(
                      icon: _paying
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                  color: Colors.white, strokeWidth: 2))
                          : const Icon(Icons.payment),
                      label: const Text('Record Payment'),
                      style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.success),
                      onPressed: _paying ? null : _recordPayment,
                    ),
                  const SizedBox(height: 16),

                  // Orders history
                  const Text('Order History',
                      style: TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 8),
                  if (_detail?['orders'] == null ||
                      (_detail!['orders'] as List).isEmpty)
                    const Text('No orders yet.',
                        style: TextStyle(color: AppTheme.textGrey))
                  else
                    ...(_detail!['orders'] as List).map((order) {
                      final total = double.parse(
                          order['total_amount']?.toString() ?? '0');
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: order['status'] == 'paid'
                                ? AppTheme.success.withOpacity(0.1)
                                : AppTheme.warning.withOpacity(0.1),
                            child: Icon(
                              order['status'] == 'paid'
                                  ? Icons.check_circle
                                  : Icons.pending,
                              color: order['status'] == 'paid'
                                  ? AppTheme.success
                                  : AppTheme.warning,
                            ),
                          ),
                          title: Text(
                            order['status'].toString().toUpperCase(),
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(
                            order['created_at']
                                    ?.toString()
                                    .substring(0, 10) ??
                                '',
                          ),
                          trailing: Text(
                            '\u20B1${total.toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppTheme.primary,
                            ),
                          ),
                        ),
                      );
                    }),

                  const SizedBox(height: 16),

                  // Payments history
                  const Text('Payment History',
                      style: TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 8),
                  if (_detail?['payments'] == null ||
                      (_detail!['payments'] as List).isEmpty)
                    const Text('No payments yet.',
                        style: TextStyle(color: AppTheme.textGrey))
                  else
                    ...(_detail!['payments'] as List).map((payment) {
                      final amount = double.parse(
                          payment['amount_paid']?.toString() ?? '0');
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: const CircleAvatar(
                            backgroundColor: AppTheme.success,
                            child: Icon(Icons.payment, color: Colors.white),
                          ),
                          title: Text(
                            '\u20B1${amount.toStringAsFixed(2)}',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(
                            payment['payment_method']
                                    ?.toString()
                                    .toUpperCase() ??
                                '',
                          ),
                          trailing: Text(
                            payment['paid_at']
                                    ?.toString()
                                    .substring(0, 10) ??
                                '',
                            style: const TextStyle(
                                fontSize: 12, color: AppTheme.textGrey),
                          ),
                        ),
                      );
                    }),
                ],
              ),
            ),
    );
  }
}