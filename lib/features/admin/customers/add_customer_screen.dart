import 'package:flutter/material.dart';
import 'package:frozen_meat_pos/core/api/api_client.dart';
import 'package:frozen_meat_pos/shared/theme/app_theme.dart';

class AddCustomerScreen extends StatefulWidget {
  final Map<String, dynamic>? customer;

  const AddCustomerScreen({super.key, this.customer});

  @override
  State<AddCustomerScreen> createState() => _AddCustomerScreenState();
}

class _AddCustomerScreenState extends State<AddCustomerScreen> {
  final _nameController    = TextEditingController();
  final _phoneController   = TextEditingController();
  final _addressController = TextEditingController();
  List<dynamic> _products  = [];
  Map<int, TextEditingController> _priceControllers = {};
  bool _loading = false;
  bool _loadingProducts = true;

  bool get isEditing => widget.customer != null;

  @override
  void initState() {
    super.initState();
    if (isEditing) {
      _nameController.text    = widget.customer!['name'] ?? '';
      _phoneController.text   = widget.customer!['phone'] ?? '';
      _addressController.text = widget.customer!['address'] ?? '';
    }
    _loadProducts();
  }

  Future<void> _loadProducts() async {
    try {
      final response = await ApiClient().dio.get('/admin/products');
      final products = response.data as List;
      setState(() {
        _products = products;
        for (final p in products) {
          _priceControllers[p['id']] = TextEditingController();
        }
      });

      if (isEditing) {
        final pricesResponse = await ApiClient().dio
            .get('/admin/customers/${widget.customer!['id']}/prices');
        final prices = pricesResponse.data as List;
        for (final price in prices) {
          final productId = price['product_id'] as int;
          if (_priceControllers.containsKey(productId)) {
            _priceControllers[productId]!.text =
                price['price_per_kg'].toString();
          }
        }
      }
    } catch (e) {
      // ignore
    } finally {
      setState(() { _loadingProducts = false; });
    }
  }

  Future<void> _save() async {
    if (_nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a customer name.')),
      );
      return;
    }

    setState(() { _loading = true; });

    try {
      final prices = _priceControllers.entries
          .where((e) => e.value.text.trim().isNotEmpty)
          .map((e) => {
                'product_id':   e.key,
                'price_per_kg': double.parse(e.value.text.trim()),
              })
          .toList();

      if (isEditing) {
        await ApiClient().dio.put(
          '/admin/customers/${widget.customer!['id']}',
          data: {
            'name':    _nameController.text.trim(),
            'phone':   _phoneController.text.trim(),
            'address': _addressController.text.trim(),
          },
        );
        if (prices.isNotEmpty) {
          await ApiClient().dio.put(
            '/admin/customers/${widget.customer!['id']}/prices',
            data: {'prices': prices},
          );
        }
      } else {
        await ApiClient().dio.post('/admin/customers', data: {
          'name':    _nameController.text.trim(),
          'phone':   _phoneController.text.trim(),
          'address': _addressController.text.trim(),
          'prices':  prices,
        });
      }

      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isEditing
              ? 'Customer updated successfully.'
              : 'Customer added successfully.'),
          backgroundColor: AppTheme.success,
        ),
      );
    } catch (e) {
      setState(() { _loading = false; });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to save customer.'),
          backgroundColor: AppTheme.danger,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Edit Customer' : 'Add Customer'),
      ),
      body: _loadingProducts
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Basic info
                  const Text('Customer Info',
                      style: TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                      labelText: 'Customer Name',
                      prefixIcon: Icon(Icons.person_outline),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _phoneController,
                    decoration: const InputDecoration(
                      labelText: 'Phone',
                      prefixIcon: Icon(Icons.phone_outlined),
                    ),
                    keyboardType: TextInputType.phone,
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _addressController,
                    decoration: const InputDecoration(
                      labelText: 'Address',
                      prefixIcon: Icon(Icons.location_on_outlined),
                    ),
                    maxLines: 2,
                  ),
                  const SizedBox(height: 24),

                  // Prices
                  const Text('Price per Product',
                      style: TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 4),
                  const Text(
                    'Set custom price per kg for each product',
                    style:
                        TextStyle(fontSize: 12, color: AppTheme.textGrey),
                  ),
                  const SizedBox(height: 12),
                  ..._products.map((product) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: TextField(
                          controller: _priceControllers[product['id']],
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration: InputDecoration(
                            labelText: product['name'],
                            prefixText: '\u20B1 ',
                            suffixText: '/kg',
                            hintText: 'Leave empty to skip',
                          ),
                        ),
                      )),
                  const SizedBox(height: 24),

                  ElevatedButton(
                    onPressed: _loading ? null : _save,
                    child: _loading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2))
                        : Text(isEditing ? 'Update Customer' : 'Add Customer'),
                  ),
                ],
              ),
            ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    for (final c in _priceControllers.values) {
      c.dispose();
    }
    super.dispose();
  }
}