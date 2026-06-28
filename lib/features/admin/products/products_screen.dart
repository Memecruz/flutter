import 'package:flutter/material.dart';
import 'package:frozen_meat_pos/core/api/api_client.dart';
import 'package:frozen_meat_pos/shared/theme/app_theme.dart';

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  List<dynamic> _products  = [];
  List<dynamic> _filtered  = [];
  bool _loading = true;
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadProducts();
    _searchController.addListener(_onSearch);
  }

  Future<void> _loadProducts() async {
    setState(() { _loading = true; });
    try {
      final response = await ApiClient().dio.get('/admin/products');
      setState(() {
        _products = response.data;
        _filtered = response.data;
      });
    } catch (e) {
      setState(() { _products = []; _filtered = []; });
    } finally {
      setState(() { _loading = false; });
    }
  }

  void _onSearch() {
    final query = _searchController.text.toLowerCase().trim();
    setState(() {
      _filtered = _products.where((p) {
        final name     = p['name']?.toString().toLowerCase() ?? '';
        final category = p['category']?.toString().toLowerCase() ?? '';
        return name.contains(query) || category.contains(query);
      }).toList();
    });
  }

  Future<void> _deleteProduct(int id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Product'),
        content: const Text('Are you sure you want to delete this product?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.danger),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await ApiClient().dio.delete('/admin/products/$id');
      _loadProducts();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Product deleted successfully.'),
          backgroundColor: AppTheme.success,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to delete product.'),
          backgroundColor: AppTheme.danger,
        ),
      );
    }
  }

  void _showProductDialog({Map<String, dynamic>? product}) {
    final nameController = TextEditingController(text: product?['name'] ?? '');
    String category = product?['category'] ?? 'chicken';

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(product == null ? 'Add Product' : 'Edit Product'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(labelText: 'Product Name'),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: category,
                decoration: const InputDecoration(labelText: 'Category'),
                items: const [
                  DropdownMenuItem(value: 'chicken', child: Text('Chicken')),
                  DropdownMenuItem(value: 'pork', child: Text('Pork')),
                  DropdownMenuItem(value: 'beef', child: Text('Beef')),
                  DropdownMenuItem(value: 'other', child: Text('Other')),
                ],
                onChanged: (val) => setDialogState(() => category = val!),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (nameController.text.trim().isEmpty) return;
                Navigator.pop(context);
                try {
                  if (product == null) {
                    await ApiClient().dio.post('/admin/products', data: {
                      'name':     nameController.text.trim(),
                      'category': category,
                    });
                  } else {
                    await ApiClient().dio.put(
                      '/admin/products/${product['id']}',
                      data: {
                        'name':     nameController.text.trim(),
                        'category': category,
                      },
                    );
                  }
                  _loadProducts();
                } catch (e) {
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Failed to save product.'),
                      backgroundColor: AppTheme.danger,
                    ),
                  );
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  Color _categoryColor(String category) {
    switch (category) {
      case 'chicken': return Colors.orange;
      case 'pork':    return Colors.pink;
      case 'beef':    return Colors.red;
      default:        return Colors.grey;
    }
  }

  IconData _categoryIcon(String category) {
    switch (category) {
      case 'chicken': return Icons.egg_outlined;
      case 'pork':    return Icons.lunch_dining;
      case 'beef':    return Icons.restaurant;
      default:        return Icons.fastfood;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Group filtered products by category
    final grouped = <String, List<dynamic>>{};
    for (final p in _filtered) {
      final cat = p['category'] as String;
      grouped.putIfAbsent(cat, () => []).add(p);
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Products'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadProducts,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showProductDialog(),
        backgroundColor: AppTheme.primary,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Search bar
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Search by name or category...',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                _searchController.clear();
                                _onSearch();
                              },
                            )
                          : null,
                    ),
                  ),
                ),

                // Results count
                if (_searchController.text.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        '${_filtered.length} result(s) found',
                        style: const TextStyle(
                            fontSize: 12, color: AppTheme.textGrey),
                      ),
                    ),
                  ),

                // Product list grouped by category
                Expanded(
                  child: _filtered.isEmpty
                      ? Center(
                          child: Text(
                            _searchController.text.isNotEmpty
                                ? 'No products found for "${_searchController.text}"'
                                : 'No products yet.',
                            style: const TextStyle(color: AppTheme.textGrey),
                          ),
                        )
                      : ListView(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 4),
                          children: grouped.entries.map((entry) {
                            final category = entry.key;
                            final items    = entry.value;

                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                      vertical: 8, horizontal: 4),
                                  child: Row(
                                    children: [
                                      Icon(_categoryIcon(category),
                                          color: _categoryColor(category),
                                          size: 18),
                                      const SizedBox(width: 6),
                                      Text(
                                        category[0].toUpperCase() +
                                            category.substring(1),
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: _categoryColor(category),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                ...items.map((product) => Card(
                                      margin:
                                          const EdgeInsets.only(bottom: 8),
                                      child: ListTile(
                                        leading: CircleAvatar(
                                          backgroundColor: _categoryColor(
                                                  product['category'])
                                              .withOpacity(0.1),
                                          child: Icon(
                                            _categoryIcon(
                                                product['category']),
                                            color: _categoryColor(
                                                product['category']),
                                          ),
                                        ),
                                        title: Text(product['name']),
                                        trailing: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            IconButton(
                                              icon: const Icon(
                                                  Icons.edit_outlined,
                                                  color: AppTheme.primary),
                                              onPressed: () =>
                                                  _showProductDialog(
                                                      product: product),
                                            ),
                                            IconButton(
                                              icon: const Icon(
                                                  Icons.delete_outline,
                                                  color: AppTheme.danger),
                                              onPressed: () =>
                                                  _deleteProduct(
                                                      product['id']),
                                            ),
                                          ],
                                        ),
                                      ),
                                    )),
                                const SizedBox(height: 8),
                              ],
                            );
                          }).toList(),
                        ),
                ),
              ],
            ),
    );
  }
}