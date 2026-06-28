import 'package:flutter/material.dart';
import 'package:frozen_meat_pos/core/api/api_client.dart';
import 'package:frozen_meat_pos/shared/theme/app_theme.dart';
import 'add_route_screen.dart';

class RoutesScreen extends StatefulWidget {
  const RoutesScreen({super.key});

  @override
  State<RoutesScreen> createState() => _RoutesScreenState();
}

class _RoutesScreenState extends State<RoutesScreen> {
  List<dynamic> _routes = [];
  bool _loading = true;
  Set<int> _selected = {};
  bool _selectMode = false;

  @override
  void initState() {
    super.initState();
    _loadRoutes();
  }

  Future<void> _loadRoutes() async {
    setState(() { _loading = true; });
    try {
      final response = await ApiClient().dio.get('/admin/routes');
      setState(() { _routes = response.data; });
    } catch (e) {
      setState(() { _routes = []; });
    } finally {
      setState(() { _loading = false; });
    }
  }

  Future<void> _closeRoute(int id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Close Route'),
        content: const Text('Are you sure you want to close this route?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.danger),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Close Route'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await ApiClient().dio.patch('/admin/routes/$id/close');
      _loadRoutes();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Route closed successfully.'),
          backgroundColor: AppTheme.success,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to close route.'),
          backgroundColor: AppTheme.danger,
        ),
      );
    }
  }

  Future<void> _deleteRoute(int id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Route'),
        content: const Text('Are you sure you want to delete this route? All associated orders will also be deleted.'),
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
      await ApiClient().dio.delete('/admin/routes/$id');
      _loadRoutes();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Route deleted successfully.'),
          backgroundColor: AppTheme.success,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to delete route.'),
          backgroundColor: AppTheme.danger,
        ),
      );
    }
  }

  Future<void> _deleteSelected() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Selected'),
        content: Text(
            'Are you sure you want to delete ${_selected.length} route(s)? All associated orders will also be deleted.'),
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
      for (final id in _selected) {
        await ApiClient().dio.delete('/admin/routes/$id');
      }
      setState(() {
        _selected.clear();
        _selectMode = false;
      });
      _loadRoutes();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Selected routes deleted successfully.'),
          backgroundColor: AppTheme.success,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to delete some routes.'),
          backgroundColor: AppTheme.danger,
        ),
      );
    }
  }

  void _toggleSelectMode() {
    setState(() {
      _selectMode = !_selectMode;
      _selected.clear();
    });
  }

  void _toggleSelect(int id) {
    setState(() {
      if (_selected.contains(id)) {
        _selected.remove(id);
      } else {
        _selected.add(id);
      }
    });
  }

  void _selectAll() {
    setState(() {
      if (_selected.length == _routes.length) {
        _selected.clear();
      } else {
        _selected = _routes.map((r) => r['id'] as int).toSet();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: _selectMode
            ? Text('${_selected.length} selected')
            : const Text('Routes'),
        actions: [
          if (_selectMode) ...[
            IconButton(
              icon: const Icon(Icons.select_all),
              tooltip: 'Select All',
              onPressed: _selectAll,
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: 'Delete Selected',
              onPressed: _selected.isEmpty ? null : _deleteSelected,
            ),
            IconButton(
              icon: const Icon(Icons.close),
              onPressed: _toggleSelectMode,
            ),
          ] else ...[
            IconButton(
              icon: const Icon(Icons.checklist),
              tooltip: 'Select',
              onPressed: _toggleSelectMode,
            ),
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: _loadRoutes,
            ),
          ],
        ],
      ),
      floatingActionButton: _selectMode
          ? null
          : FloatingActionButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AddRouteScreen()),
              ).then((_) => _loadRoutes()),
              backgroundColor: AppTheme.primary,
              child: const Icon(Icons.add, color: Colors.white),
            ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _routes.isEmpty
              ? const Center(child: Text('No routes yet.'))
              : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: _routes.length,
                  itemBuilder: (context, index) {
                    final route    = _routes[index];
                    final isOpen   = route['status'] == 'open';
                    final id       = route['id'] as int;
                    final isSelected = _selected.contains(id);

                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      color: isSelected
                          ? AppTheme.primary.withOpacity(0.08)
                          : null,
                      child: ListTile(
                        leading: _selectMode
                            ? Checkbox(
                                value: isSelected,
                                onChanged: (_) => _toggleSelect(id),
                                activeColor: AppTheme.primary,
                              )
                            : CircleAvatar(
                                backgroundColor: isOpen
                                    ? AppTheme.success.withOpacity(0.1)
                                    : AppTheme.textGrey.withOpacity(0.1),
                                child: Icon(
                                  Icons.route,
                                  color: isOpen
                                      ? AppTheme.success
                                      : AppTheme.textGrey,
                                ),
                              ),
                        title: Text(
                          route['name'],
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          route['date']?.toString().substring(0, 10) ?? '',
                          style: const TextStyle(fontSize: 12),
                        ),
                        trailing: _selectMode
                            ? null
                            : Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: isOpen
                                          ? AppTheme.success.withOpacity(0.1)
                                          : AppTheme.textGrey.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      isOpen ? 'OPEN' : 'CLOSED',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        color: isOpen
                                            ? AppTheme.success
                                            : AppTheme.textGrey,
                                      ),
                                    ),
                                  ),
                                  if (isOpen) ...[
                                    IconButton(
                                      icon: const Icon(Icons.lock_outline,
                                          color: AppTheme.warning),
                                      tooltip: 'Close Route',
                                      onPressed: () => _closeRoute(id),
                                    ),
                                  ],
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline,
                                        color: AppTheme.danger),
                                    tooltip: 'Delete',
                                    onPressed: () => _deleteRoute(id),
                                  ),
                                ],
                              ),
                        onTap: _selectMode ? () => _toggleSelect(id) : null,
                        onLongPress: !_selectMode
                            ? () {
                                _toggleSelectMode();
                                _toggleSelect(id);
                              }
                            : null,
                      ),
                    );
                  },
                ),
    );
  }
}