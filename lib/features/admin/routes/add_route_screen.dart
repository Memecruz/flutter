import 'package:flutter/material.dart';
import 'package:frozen_meat_pos/core/api/api_client.dart';
import 'package:frozen_meat_pos/shared/theme/app_theme.dart';

class AddRouteScreen extends StatefulWidget {
  const AddRouteScreen({super.key});

  @override
  State<AddRouteScreen> createState() => _AddRouteScreenState();
}

class _AddRouteScreenState extends State<AddRouteScreen> {
  final _nameController = TextEditingController(text: 'Route 1');
  DateTime _selectedDate = DateTime.now();
  List<dynamic> _customers = [];
  List<dynamic> _drivers   = [];
  List<Map<String, dynamic>> _stops = [];
  bool _loading    = false;
  bool _loadingData = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final customersRes = await ApiClient().dio.get('/admin/customers');
      final driversRes   = await ApiClient().dio.get('/admin/users');
      setState(() {
        _customers = customersRes.data;
        _drivers   = driversRes.data;
      });
    } catch (e) {
      // ignore
    } finally {
      setState(() { _loadingData = false; });
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  void _addStop() {
    if (_customers.isEmpty || _drivers.isEmpty) return;
    setState(() {
      _stops.add({
        'customer_id': _customers[0]['id'],
        'pos_user_id': _drivers[0]['id'],
        'sort_order':  _stops.length,
      });
    });
  }

  void _removeStop(int index) {
    setState(() { _stops.removeAt(index); });
  }

  Future<void> _save() async {
    if (_stops.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please add at least one customer stop.')),
      );
      return;
    }

    setState(() { _loading = true; });

    try {
      await ApiClient().dio.post('/admin/routes', data: {
        'name':      _nameController.text.trim(),
        'date':      _selectedDate.toIso8601String().substring(0, 10),
        'customers': _stops,
      });

      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Route created successfully.'),
          backgroundColor: AppTheme.success,
        ),
      );
    } catch (e) {
      setState(() { _loading = false; });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to create route. A route may already exist for this date.'),
          backgroundColor: AppTheme.danger,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Create Route')),
      body: _loadingData
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Route name
                  TextField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                      labelText: 'Route Name',
                      prefixIcon: Icon(Icons.route),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Date picker
                  InkWell(
                    onTap: _pickDate,
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Delivery Date',
                        prefixIcon: Icon(Icons.calendar_today),
                      ),
                      child: Text(
                        _selectedDate.toIso8601String().substring(0, 10),
                        style: const TextStyle(fontSize: 16),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Customer stops
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Customer Stops',
                          style: TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 16)),
                      TextButton.icon(
                        icon: const Icon(Icons.add),
                        label: const Text('Add Stop'),
                        onPressed: _addStop,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  if (_stops.isEmpty)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Text('No stops added yet.',
                            style: TextStyle(color: AppTheme.textGrey)),
                      ),
                    )
                  else
                    ..._stops.asMap().entries.map((entry) {
                      final index = entry.key;
                      final stop  = entry.value;

                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text('Stop ${index + 1}',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold)),
                                  IconButton(
                                    icon: const Icon(Icons.remove_circle,
                                        color: AppTheme.danger),
                                    onPressed: () => _removeStop(index),
                                  ),
                                ],
                              ),
                              DropdownButtonFormField<int>(
                                value: stop['customer_id'] as int,
                                decoration: const InputDecoration(
                                    labelText: 'Customer'),
                                items: _customers.map<DropdownMenuItem<int>>(
                                    (c) => DropdownMenuItem(
                                          value: c['id'] as int,
                                          child: Text(c['name']),
                                        )).toList(),
                                onChanged: (val) => setState(
                                    () => stop['customer_id'] = val!),
                              ),
                              const SizedBox(height: 8),
                              DropdownButtonFormField<int>(
                                value: stop['pos_user_id'] as int,
                                decoration: const InputDecoration(
                                    labelText: 'Assigned Driver'),
                                items: _drivers.map<DropdownMenuItem<int>>(
                                    (d) => DropdownMenuItem(
                                          value: d['id'] as int,
                                          child: Text(d['name']),
                                        )).toList(),
                                onChanged: (val) => setState(
                                    () => stop['pos_user_id'] = val!),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  const SizedBox(height: 24),

                  ElevatedButton(
                    onPressed: _loading ? null : _save,
                    child: _loading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2))
                        : const Text('Create Route'),
                  ),
                ],
              ),
            ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }
}