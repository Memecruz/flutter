import 'package:flutter/material.dart';
import 'package:frozen_meat_pos/core/api/api_client.dart';
import 'package:frozen_meat_pos/shared/theme/app_theme.dart';
import 'shift_detail_screen.dart';

class ShiftsScreen extends StatefulWidget {
  const ShiftsScreen({super.key});

  @override
  State<ShiftsScreen> createState() => _ShiftsScreenState();
}

class _ShiftsScreenState extends State<ShiftsScreen> {
  List<dynamic> _shifts = [];
  bool _loading = true;
  Set<int> _selected = {};
  bool _selectMode = false;

  @override
  void initState() {
    super.initState();
    _loadShifts();
  }

  Future<void> _loadShifts() async {
    setState(() { _loading = true; });
    try {
      final response = await ApiClient().dio.get('/admin/shifts');
      setState(() { _shifts = response.data; });
    } catch (e) {
      setState(() { _shifts = []; });
    } finally {
      setState(() { _loading = false; });
    }
  }

  Future<void> _deleteShift(int id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Shift'),
        content: const Text('Are you sure you want to delete this shift record?'),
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
      await ApiClient().dio.delete('/admin/shifts/$id');
      _loadShifts();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Shift deleted successfully.'),
          backgroundColor: AppTheme.success,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to delete shift.'),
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
            'Are you sure you want to delete ${_selected.length} shift record(s)?'),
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
        await ApiClient().dio.delete('/admin/shifts/$id');
      }
      setState(() {
        _selected.clear();
        _selectMode = false;
      });
      _loadShifts();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Selected shifts deleted successfully.'),
          backgroundColor: AppTheme.success,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to delete some shifts.'),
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
      if (_selected.length == _shifts.length) {
        _selected.clear();
      } else {
        _selected = _shifts.map((s) => s['id'] as int).toSet();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: _selectMode
            ? Text('${_selected.length} selected')
            : const Text('Shift Records'),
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
              onPressed: _loadShifts,
            ),
          ],
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _shifts.isEmpty
              ? const Center(child: Text('No shift records yet.'))
              : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: _shifts.length,
                  itemBuilder: (context, index) {
                    final shift  = _shifts[index];
                    final driver = shift['pos_user']?['name'] ?? 'Driver';
                    final route  = shift['route']?['name'] ?? 'Route';
                    final closed = shift['closed_at'] != null;
                    final date   = shift['opened_at']
                            ?.toString()
                            .substring(0, 10) ??
                        '';
                    final id     = shift['id'] as int;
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
                                backgroundColor: closed
                                    ? AppTheme.success.withOpacity(0.1)
                                    : AppTheme.warning.withOpacity(0.1),
                                child: Icon(
                                  closed
                                      ? Icons.check_circle
                                      : Icons.access_time,
                                  color: closed
                                      ? AppTheme.success
                                      : AppTheme.warning,
                                ),
                              ),
                        title: Text(
                          driver,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(route),
                            Text(date,
                                style: const TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.textGrey)),
                          ],
                        ),
                        trailing: _selectMode
                            ? null
                            : Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Column(
                                    mainAxisAlignment:
                                        MainAxisAlignment.center,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.end,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 8, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: closed
                                              ? AppTheme.success
                                                  .withOpacity(0.1)
                                              : AppTheme.warning
                                                  .withOpacity(0.1),
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                        child: Text(
                                          closed ? 'CLOSED' : 'OPEN',
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                            color: closed
                                                ? AppTheme.success
                                                : AppTheme.warning,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        '\u20B1${double.parse(shift['total_sales']?.toString() ?? '0').toStringAsFixed(2)}',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: AppTheme.primary,
                                        ),
                                      ),
                                    ],
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline,
                                        color: AppTheme.danger),
                                    onPressed: () => _deleteShift(id),
                                  ),
                                ],
                              ),
                        onTap: _selectMode
                            ? () => _toggleSelect(id)
                            : () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        ShiftDetailScreen(shift: shift),
                                  ),
                                );
                              },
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