import 'package:flutter/material.dart';
import 'package:frozen_meat_pos/core/api/api_client.dart';
import 'package:frozen_meat_pos/core/services/session_service.dart';
import 'package:frozen_meat_pos/shared/theme/app_theme.dart';
import 'package:frozen_meat_pos/features/auth/login_screen.dart';
import 'package:frozen_meat_pos/features/pos/shift/daily_summary_screen.dart';

class ShiftSummaryScreen extends StatefulWidget {
  const ShiftSummaryScreen({super.key});

  @override
  State<ShiftSummaryScreen> createState() => _ShiftSummaryScreenState();
}

class _ShiftSummaryScreenState extends State<ShiftSummaryScreen> {
  Map<String, dynamic>? _summary;
  bool _loading = false;
  bool _closed = false;
  String? _error;

  Future<void> _closeShift() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Close Shift'),
        content: const Text(
            'Are you sure you want to close your shift? This cannot be undone.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.danger),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Close Shift'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() { _loading = true; _error = null; });

    try {
      final response = await ApiClient().dio.post('/pos/shift/close');
      await SessionService().saveShiftSummary(response.data);
      await SessionService().markShiftClosed();
      setState(() {
        _summary = response.data;
        _closed  = true;
      });
    } catch (e) {
      setState(() { _error = 'Failed to close shift. Try again.'; });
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Close Shift'),
        automaticallyImplyLeading: !_closed,
      ),
      body: _closed && _summary != null
          ? _buildSummary()
          : _buildConfirmation(),
    );
  }

  Widget _buildConfirmation() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.summarize_outlined,
                size: 80, color: AppTheme.primary),
            const SizedBox(height: 24),
            const Text(
              'Close Your Shift?',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            const Text(
              'This will finalize all orders and generate your shift summary.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppTheme.textGrey),
            ),
            const SizedBox(height: 32),
            if (_error != null) ...[
              Text(_error!,
                  style: const TextStyle(color: AppTheme.danger),
                  textAlign: TextAlign.center),
              const SizedBox(height: 16),
            ],
            ElevatedButton.icon(
              icon: _loading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2))
                  : const Icon(Icons.lock_outline),
              label: const Text('Close Shift', style: TextStyle(fontSize: 16)),
              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.danger),
              onPressed: _loading ? null : _closeShift,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummary() {
    final summary = _summary!;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            color: AppTheme.success.withOpacity(0.1),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  const Icon(Icons.check_circle,
                      color: AppTheme.success, size: 48),
                  const SizedBox(height: 8),
                  const Text(
                    'Shift Closed!',
                    style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.success),
                  ),
                  Text(
                    'Total Orders: ${summary['total_orders']}',
                    style: const TextStyle(color: AppTheme.textGrey),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Shift Breakdown',
                      style: TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 16)),
                  const Divider(),
                  _SummaryRow(
                    label: 'Grand Total Delivered',
                    value: '\u20B1${_fmt(summary['total_sales'])}',
                    bold: true,
                    valueColor: AppTheme.primary,
                  ),
                  _SummaryRow(
                    label: 'Cash Collected',
                    value: '\u20B1${_fmt(summary['total_cash'])}',
                    valueColor: AppTheme.success,
                  ),
                  _SummaryRow(
                    label: 'GCash Collected',
                    value: '\u20B1${_fmt(summary['total_gcash'])}',
                    valueColor: AppTheme.success,
                  ),
                  _SummaryRow(
                    label: 'Total Collected',
                    value: '\u20B1${_fmt(summary['total_collected'])}',
                    bold: true,
                    valueColor: AppTheme.success,
                  ),
                  const Divider(),
                  _SummaryRow(
                    label: 'Same Day Pending',
                    value: '\u20B1${_fmt(summary['same_day_pending'])}',
                    valueColor: AppTheme.warning,
                  ),
                  _SummaryRow(
                    label: 'Consignment Added',
                    value: '\u20B1${_fmt(summary['consignment_added'])}',
                    valueColor: AppTheme.warning,
                  ),
                  _SummaryRow(
                    label: 'Utang Added',
                    value: '\u20B1${_fmt(summary['utang_added'])}',
                    valueColor: AppTheme.danger,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            icon: const Icon(Icons.check_circle_outline),
            label: const Text('Done'),
            onPressed: () {
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(
                  builder: (_) => DailySummaryScreen(
                    shiftSummary: _summary!,
                  ),
                ),
                (route) => false,
              );
            },
          ),
        ],
      ),
    );
  }

  String _fmt(dynamic value) {
    final d = double.tryParse(value?.toString() ?? '0') ?? 0;
    return d.toStringAsFixed(2);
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
      padding: const EdgeInsets.symmetric(vertical: 6),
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