import 'package:flutter/material.dart';
import 'package:frozen_meat_pos/core/api/api_client.dart';
import 'package:frozen_meat_pos/shared/theme/app_theme.dart';

class PaymentsScreen extends StatefulWidget {
  const PaymentsScreen({super.key});

  @override
  State<PaymentsScreen> createState() => _PaymentsScreenState();
}

class _PaymentsScreenState extends State<PaymentsScreen> {
  List<dynamic> _customers = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadCustomers();
  }

  Future<void> _loadCustomers() async {
    setState(() { _loading = true; });
    try {
      final response = await ApiClient().dio.get('/admin/customers');
      final all = response.data as List;
      setState(() {
        // Only show customers with outstanding balance
        _customers = all.where((c) =>
            double.parse(c['balance']?.toString() ?? '0') > 0).toList();
      });
    } catch (e) {
      setState(() { _customers = []; });
    } finally {
      setState(() { _loading = false; });
    }
  }

  Future<void> _recordPayment(Map<String, dynamic> customer) async {
    final amountController = TextEditingController();
    final notesController  = TextEditingController();
    String method = 'cash';
    final balance = double.parse(customer['balance']?.toString() ?? '0');

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(customer['name']),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.danger.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Outstanding Balance',
                          style: TextStyle(fontWeight: FontWeight.bold)),
                      Text(
                        '\u20B1${balance.toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppTheme.danger,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: amountController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Amount Paid',
                    prefixText: '\u20B1 ',
                  ),
                  onChanged: (_) => setDialogState(() {}),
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
                  decoration: const InputDecoration(
                    labelText: 'Notes (optional)',
                    hintText: 'e.g. bank transfer, cheque',
                  ),
                ),
                const SizedBox(height: 12),
                if (amountController.text.isNotEmpty) ...[
                  const Divider(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Balance After'),
                      Text(
                        '\u20B1${(balance - (double.tryParse(amountController.text) ?? 0)).toStringAsFixed(2)}',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: (balance - (double.tryParse(amountController.text) ?? 0)) > 0
                              ? AppTheme.danger
                              : AppTheme.success,
                        ),
                      ),
                    ],
                  ),
                ],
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
              child: const Text('Record Payment'),
            ),
          ],
        ),
      ),
    );

    if (confirm != true) return;
    if (amountController.text.trim().isEmpty) return;

    try {
      await ApiClient().dio.post(
        '/admin/customers/${customer['id']}/payment',
        data: {
          'amount_paid':    double.parse(amountController.text.trim()),
          'payment_method': method,
          'notes':          notesController.text.trim(),
        },
      );
      await _loadCustomers();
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
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Balance Payments'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadCustomers,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _customers.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: const [
                      Icon(Icons.check_circle_outline,
                          size: 64, color: AppTheme.success),
                      SizedBox(height: 16),
                      Text(
                        'No outstanding balances!',
                        style: TextStyle(
                          fontSize: 16,
                          color: AppTheme.success,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'All customers are fully paid.',
                        style: TextStyle(color: AppTheme.textGrey),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: _customers.length,
                  itemBuilder: (context, index) {
                    final customer = _customers[index];
                    final balance  = double.parse(
                        customer['balance']?.toString() ?? '0');

                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: AppTheme.danger.withOpacity(0.1),
                          child: Text(
                            customer['name'][0].toUpperCase(),
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppTheme.danger,
                            ),
                          ),
                        ),
                        title: Text(
                          customer['name'],
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: customer['phone'] != null
                            ? Text(customer['phone'],
                                style: const TextStyle(fontSize: 12))
                            : null,
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '\u20B1${balance.toStringAsFixed(2)}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: AppTheme.danger,
                                fontSize: 16,
                              ),
                            ),
                            const Text('Balance',
                                style: TextStyle(
                                    fontSize: 11, color: AppTheme.textGrey)),
                          ],
                        ),
                        onTap: () => _recordPayment(customer),
                      ),
                    );
                  },
                ),
    );
  }
}