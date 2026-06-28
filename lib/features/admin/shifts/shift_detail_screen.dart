import 'package:flutter/material.dart';
import 'package:frozen_meat_pos/shared/theme/app_theme.dart';

class ShiftDetailScreen extends StatelessWidget {
  final Map<String, dynamic> shift;

  const ShiftDetailScreen({super.key, required this.shift});

  String _fmt(dynamic value) {
    final d = double.tryParse(value?.toString() ?? '0') ?? 0;
    return d.toStringAsFixed(2);
  }

  @override
  Widget build(BuildContext context) {
    final driver  = shift['pos_user']?['name'] ?? 'Driver';
    final route   = shift['route']?['name'] ?? 'Route';
    final date    = shift['opened_at']?.toString().substring(0, 10) ?? '';
    final closed  = shift['closed_at'] != null;

    return Scaffold(
      appBar: AppBar(
        title: Text('$driver — $date'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header card
            Card(
              color: closed
                  ? AppTheme.success.withOpacity(0.05)
                  : AppTheme.warning.withOpacity(0.05),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Icon(
                      closed ? Icons.check_circle : Icons.access_time,
                      color: closed ? AppTheme.success : AppTheme.warning,
                      size: 48,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      driver,
                      style: const TextStyle(
                          fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    Text(route,
                        style: const TextStyle(color: AppTheme.textGrey)),
                    Text(date,
                        style: const TextStyle(color: AppTheme.textGrey)),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: closed
                            ? AppTheme.success.withOpacity(0.1)
                            : AppTheme.warning.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        closed ? 'SHIFT CLOSED' : 'SHIFT OPEN',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: closed ? AppTheme.success : AppTheme.warning,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Breakdown card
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
                    _Row(
                      label: 'Grand Total Sales',
                      value: '\u20B1${_fmt(shift['total_sales'])}',
                      bold: true,
                      valueColor: AppTheme.primary,
                    ),
                    _Row(
                      label: 'Total Collected',
                      value: '\u20B1${_fmt(shift['total_collected'])}',
                      bold: true,
                      valueColor: AppTheme.success,
                    ),
                    const Divider(),
                    _Row(
                      label: 'Same Day Pending',
                      value: '\u20B1${_fmt(shift['total_same_day_pending'])}',
                      valueColor: AppTheme.warning,
                    ),
                    _Row(
                      label: 'Consignment',
                      value: '\u20B1${_fmt(shift['total_consignment'])}',
                      valueColor: AppTheme.warning,
                    ),
                    _Row(
                      label: 'Utang Added',
                      value: '\u20B1${_fmt(shift['total_utang'])}',
                      valueColor: AppTheme.danger,
                    ),
                    const Divider(),
                    _Row(
                      label: 'Shift Opened',
                      value: shift['opened_at']?.toString().substring(0, 16) ?? '—',
                    ),
                    _Row(
                      label: 'Shift Closed',
                      value: shift['closed_at']?.toString().substring(0, 16) ?? '—',
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  final bool bold;

  const _Row({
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