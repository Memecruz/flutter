import 'package:flutter/material.dart';
import 'package:frozen_meat_pos/core/api/api_client.dart';
import 'package:frozen_meat_pos/core/services/session_service.dart';
import 'package:frozen_meat_pos/shared/theme/app_theme.dart';
import 'package:frozen_meat_pos/features/auth/login_screen.dart';
import 'package:frozen_meat_pos/features/pos/order/order_screen.dart';
import 'package:frozen_meat_pos/features/pos/shift/shift_summary_screen.dart';
import 'package:frozen_meat_pos/features/pos/receipt/receipt_history_screen.dart';

class PosScreen extends StatefulWidget {
  const PosScreen({super.key});

  @override
  State<PosScreen> createState() => _PosScreenState();
}

class _PosScreenState extends State<PosScreen> {
  Map<String, dynamic>? _route;
  List<dynamic> _stops = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadRoute();
  }

  Future<void> _loadRoute() async {
    setState(() { _loading = true; _error = null; });
    try {
      final response = await ApiClient().dio.get('/pos/route/today');
      final data = response.data;
      setState(() {
        _route = data;
        _stops = data['route_customers'] ?? [];
      });
    } catch (e) {
      setState(() { _error = 'No route assigned for today.'; });
    } finally {
      setState(() { _loading = false; });
    }
  }

  Future<void> _logout(BuildContext context) async {
    try { await ApiClient().dio.post('/logout'); } catch (_) {}
    await ApiClient().clearToken();
    await SessionService().clear();
    if (!context.mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'delivered': return AppTheme.warning;
      case 'paid':      return AppTheme.success;
      default:          return AppTheme.textGrey;
    }
  }

  IconData _statusIcon(String status) {
    switch (status) {
      case 'delivered': return Icons.local_shipping;
      case 'paid':      return Icons.check_circle;
      default:          return Icons.radio_button_unchecked;
    }
  }

  Map<String, dynamic>? _getOrderForCustomer(int customerId) {
    final orders = (_route?['orders'] as List?) ?? [];
    try {
      return orders.firstWhere(
        (o) => o['customer_id'] == customerId,
      ) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final user  = SessionService().user;
    final shift = SessionService().shift;

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Route'),
        actions: [
          IconButton(
            icon: const Icon(Icons.receipt_long),
            tooltip: 'Receipt History',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ReceiptHistoryScreen()),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadRoute,
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => _logout(context),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.route, size: 64, color: AppTheme.textGrey),
                      const SizedBox(height: 16),
                      Text(_error!, style: const TextStyle(color: AppTheme.textGrey)),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: _loadRoute,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : Column(
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      color: AppTheme.primary.withOpacity(0.05),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user?['name'] ?? 'Driver',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          Text(
                            _route?['name'] ?? '',
                            style: const TextStyle(color: AppTheme.textGrey),
                          ),
                          if (shift != null)
                            Text(
                              'Shift started: ${shift['opened_at']?.toString().substring(0, 16) ?? ''}',
                              style: const TextStyle(
                                  fontSize: 12, color: AppTheme.textGrey),
                            ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: _stops.isEmpty
                          ? const Center(child: Text('No customers assigned.'))
                          : ListView.builder(
                              padding: const EdgeInsets.all(12),
                              itemCount: _stops.length,
                              itemBuilder: (context, index) {
                                final stop     = _stops[index];
                                final customer = stop['customer'];
                                final order    = _getOrderForCustomer(customer['id']);
                                final status   = order?['status'] ?? 'draft';

                                return Card(
                                  margin: const EdgeInsets.only(bottom: 10),
                                  child: ListTile(
                                    leading: CircleAvatar(
                                      backgroundColor: _statusColor(status).withOpacity(0.1),
                                      child: Icon(
                                        _statusIcon(status),
                                        color: _statusColor(status),
                                      ),
                                    ),
                                    title: Text(
                                      customer['name'],
                                      style: const TextStyle(fontWeight: FontWeight.bold),
                                    ),
                                    subtitle: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        if (customer['address'] != null)
                                          Text(customer['address'],
                                              style: const TextStyle(fontSize: 12)),
                                        Text(
                                          'Balance: \u20B1${double.parse(customer['balance'].toString()).toStringAsFixed(2)}',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: double.parse(customer['balance'].toString()) > 0
                                                ? AppTheme.danger
                                                : AppTheme.success,
                                          ),
                                        ),
                                      ],
                                    ),
                                    trailing: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 8, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: _statusColor(status).withOpacity(0.1),
                                            borderRadius: BorderRadius.circular(12),
                                          ),
                                          child: Text(
                                            status.toUpperCase(),
                                            style: TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                              color: _statusColor(status),
                                            ),
                                          ),
                                        ),
                                        const Icon(Icons.chevron_right),
                                      ],
                                    ),
                                    onTap: () {
                                      if (order == null) return;
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => OrderScreen(
                                            order: order,
                                            customer: customer,
                                          ),
                                        ),
                                      ).then((_) => _loadRoute());
                                    },
                                  ),
                                );
                              },
                            ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.summarize_outlined),
                        label: const Text('Close Shift'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.danger,
                        ),
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const ShiftSummaryScreen(),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
    );
  }
} 