import 'package:flutter/material.dart';
import 'package:frozen_meat_pos/core/api/api_client.dart';
import 'package:frozen_meat_pos/shared/theme/app_theme.dart';
import 'package:frozen_meat_pos/features/pos/pos_screen.dart';

class PaymentScreen extends StatefulWidget {
  final Map<String, dynamic> order;
  final Map<String, dynamic> customer;

  const PaymentScreen({
    super.key,
    required this.order,
    required this.customer,
  });

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  final _amountController = TextEditingController();
  String _paymentMethod = 'cash';
  bool _saving = false;
  String? _error;

  double get _orderTotal =>
      double.tryParse(widget.order['total_amount']?.toString() ?? '0') ?? 0;

  double get _balance =>
      double.tryParse(widget.customer['balance']?.toString() ?? '0') ?? 0;

  double get _totalDue => _orderTotal + _balance;

  double get _amountPaid =>
      double.tryParse(_amountController.text) ?? 0;

  double get _balanceAfter => _totalDue - _amountPaid;

  void _setQuickAmount(double amount) {
    setState(() {
      _amountController.text = amount.toStringAsFixed(2);
    });
  }

  Future<void> _collectPayment() async {
    if (_amountPaid <= 0) {
      setState(() { _error = 'Please enter a valid amount.'; });
      return;
    }

    setState(() { _saving = true; _error = null; });

    try {
      await ApiClient().dio.post(
        '/pos/orders/${widget.order['id']}/payment',
        data: {
          'amount_paid':     _amountPaid,
          'payment_method':  _paymentMethod,
        },
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Payment recorded successfully!'),
          backgroundColor: AppTheme.success,
        ),
      );

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const PosScreen()),
        (route) => false,
      );
    } catch (e) {
      setState(() { _error = 'Failed to record payment. Try again.'; });
    } finally {
      setState(() { _saving = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.customer['name']),
            const Text('Collect Payment',
                style: TextStyle(fontSize: 12, color: Colors.white70)),
          ],
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Summary card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _SummaryRow(
                      label: 'Order Total',
                      value: '₱${_orderTotal.toStringAsFixed(2)}',
                    ),
                    if (_balance > 0) ...[
                      const Divider(),
                      _SummaryRow(
                        label: 'Previous Balance',
                        value: '₱${_balance.toStringAsFixed(2)}',
                        valueColor: AppTheme.danger,
                      ),
                    ],
                    const Divider(),
                    _SummaryRow(
                      label: 'Total Due',
                      value: '₱${_totalDue.toStringAsFixed(2)}',
                      valueColor: AppTheme.primary,
                      bold: true,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Payment method
            const Text('Payment Method',
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _MethodChip(
                  label: 'Cash',
                  icon: Icons.money,
                  selected: _paymentMethod == 'cash',
                  onTap: () => setState(() => _paymentMethod = 'cash'),
                ),
                _MethodChip(
                  label: 'GCash',
                  icon: Icons.phone_android,
                  selected: _paymentMethod == 'gcash',
                  onTap: () => setState(() => _paymentMethod = 'gcash'),
                ),
                _MethodChip(
                  label: 'Same Day',
                  icon: Icons.schedule,
                  selected: _paymentMethod == 'same_day',
                  onTap: () => setState(() => _paymentMethod = 'same_day'),
                ),
                _MethodChip(
                  label: 'Partial',
                  icon: Icons.pie_chart_outline,
                  selected: _paymentMethod == 'partial',
                  onTap: () => setState(() => _paymentMethod = 'partial'),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Amount input
            const Text('Amount to Collect',
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            TextField(
              controller: _amountController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              decoration: const InputDecoration(
                prefixText: '₱ ',
                prefixStyle: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                hintText: '0.00',
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 12),

            // Quick amount buttons
            const Text('Quick Amounts',
                style: TextStyle(fontSize: 12, color: AppTheme.textGrey)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _totalDue,
                _orderTotal,
                500,
                1000,
                2000,
                5000,
              ].map((amount) {
                final a = amount is double ? amount : amount.toDouble();
                return OutlinedButton(
                  onPressed: () => _setQuickAmount(a),
                  style: OutlinedButton.styleFrom(
                    minimumSize: Size.zero,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                  child: Text('₱${a.toStringAsFixed(0)}'),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),

            // Balance preview
            if (_amountPaid > 0) ...[
              Card(
                color: _balanceAfter > 0
                    ? AppTheme.danger.withOpacity(0.05)
                    : AppTheme.success.withOpacity(0.05),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _balanceAfter > 0 ? 'Remaining Balance' : 'Change',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        '₱${_balanceAfter.abs().toStringAsFixed(2)}',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                          color: _balanceAfter > 0
                              ? AppTheme.danger
                              : AppTheme.success,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],

            // Error
            if (_error != null) ...[
              Text(_error!,
                  style: const TextStyle(color: AppTheme.danger),
                  textAlign: TextAlign.center),
              const SizedBox(height: 8),
            ],

            // Collect button
            ElevatedButton.icon(
              icon: _saving
                  ? const SizedBox(
                      width: 18, height: 18,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2))
                  : const Icon(Icons.check_circle_outline),
              label: const Text('Collect Payment',
                  style: TextStyle(fontSize: 16)),
              style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.success),
              onPressed: _saving ? null : _collectPayment,
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  final bool bold;

  const _SummaryRow({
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
                  fontWeight: bold ? FontWeight.bold : FontWeight.normal)),
          Text(value,
              style: TextStyle(
                fontWeight: bold ? FontWeight.bold : FontWeight.normal,
                color: valueColor,
                fontSize: bold ? 16 : 14,
              )),
        ],
      ),
    );
  }
}

class _MethodChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _MethodChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? AppTheme.primary.withOpacity(0.1)
              : Colors.grey.withOpacity(0.1),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? AppTheme.primary : Colors.grey.shade300,
            width: 2,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon,
                size: 16,
                color: selected ? AppTheme.primary : AppTheme.textGrey),
            const SizedBox(width: 6),
            Text(label,
                style: TextStyle(
                  color: selected ? AppTheme.primary : AppTheme.textGrey,
                  fontWeight:
                      selected ? FontWeight.bold : FontWeight.normal,
                )),
          ],
        ),
      ),
    );
  }
}