import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/constants/app_constants.dart';
import '../../../models/watchlist.dart';
import '../../../widgets/empty_state.dart';
import 'watchlist_controller.dart';
import 'widgets/stock_picker_sheet.dart';
import 'widgets/watchlist_row.dart';

class WatchlistView extends GetView<WatchlistController> {
  const WatchlistView({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final watchlists = controller.watchlists;
      if (watchlists.isEmpty) {
        return EmptyState(
          icon: Icons.bookmark_border,
          title: 'No watchlists yet',
          message:
              'Create a watchlist to organize and track your favorite NSE stocks in real time.',
          actionLabel: 'Create watchlist',
          onAction: () => _showNameDialog(context),
        );
      }

      final active = controller.activeWatchlist ?? watchlists.first;

      return Column(
        children: [
          _WatchlistSelectorBar(
            watchlists: watchlists,
            active: active,
            onSelect: controller.selectWatchlist,
            onCreate: () => _showNameDialog(context),
            onRename: () => _showNameDialog(context, existing: active),
            onDelete: () => _confirmDelete(context, active),
            onAddStocks: () => _openStockPicker(context, active),
          ),
          const Divider(),
          Expanded(
            child: active.symbols.isEmpty
                ? EmptyState(
                    icon: Icons.playlist_add,
                    title: '${active.name} is empty',
                    message:
                        'Add stocks from the 10-stock catalog to monitor live ticks.',
                    actionLabel: 'Add stocks',
                    onAction: () => _openStockPicker(context, active),
                  )
                : ReorderableListView.builder(
                    buildDefaultDragHandles: false,
                    itemCount: active.symbols.length,
                    onReorder: (oldIndex, newIndex) => controller.reorderStock(
                      active.id,
                      oldIndex,
                      newIndex,
                    ),
                    itemBuilder: (context, index) {
                      final symbol = active.symbols[index];
                      return Column(
                        key: ValueKey('${active.id}::$symbol'),
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          WatchlistRow(
                            symbol: symbol,
                            index: index,
                            onTap: () => controller.openOrderTicket(symbol),
                            onRemove: () => controller.removeStock(
                              active.id,
                              symbol,
                              index,
                            ),
                          ),
                          const Divider(),
                        ],
                      );
                    },
                  ),
          ),
        ],
      );
    });
  }

  Future<void> _openStockPicker(
    BuildContext context,
    Watchlist watchlist,
  ) async {
    final selected = await StockPickerSheet.show(
      context,
      watchlistName: watchlist.name,
      existingSymbols: watchlist.symbols.toSet(),
    );
    if (selected != null && selected.isNotEmpty) {
      await controller.addStocks(watchlist.id, selected);
    }
  }

  Future<void> _showNameDialog(
    BuildContext context, {
    Watchlist? existing,
  }) {
    return showDialog<void>(
      context: context,
      builder: (_) => _WatchlistNameDialog(
        existing: existing,
        onSubmit: (name) => existing == null
            ? controller.createWatchlist(name)
            : controller.renameWatchlist(existing.id, name),
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    Watchlist watchlist,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Watchlist?'),
          content: Text(
            'Remove "${watchlist.name}" (${watchlist.symbols.length} stocks)? This cannot be undone.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.error,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      await controller.deleteWatchlist(watchlist.id);
    }
  }
}

class _WatchlistSelectorBar extends StatelessWidget {
  const _WatchlistSelectorBar({
    required this.watchlists,
    required this.active,
    required this.onSelect,
    required this.onCreate,
    required this.onRename,
    required this.onDelete,
    required this.onAddStocks,
  });

  final List<Watchlist> watchlists;
  final Watchlist active;
  final ValueChanged<String> onSelect;
  final VoidCallback onCreate;
  final VoidCallback onRename;
  final VoidCallback onDelete;
  final VoidCallback onAddStocks;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      color: theme.colorScheme.surfaceContainerLow,
      padding: const EdgeInsets.fromLTRB(12, 8, 6, 8),
      child: Row(
        children: [
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final wl in watchlists) ...[
                    ChoiceChip(
                      label: Text('${wl.name} (${wl.symbols.length})'),
                      selected: wl.id == active.id,
                      visualDensity: VisualDensity.compact,
                      onSelected: (_) => onSelect(wl.id),
                    ),
                    const SizedBox(width: 6),
                  ],
                  ActionChip(
                    avatar: const Icon(Icons.add, size: 16),
                    label: const Text('New'),
                    visualDensity: VisualDensity.compact,
                    onPressed: onCreate,
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            tooltip: 'Add stocks',
            visualDensity: VisualDensity.compact,
            onPressed: onAddStocks,
            icon: const Icon(Icons.add_chart),
          ),
          PopupMenuButton<String>(
            tooltip: 'Watchlist options',
            onSelected: (value) {
              if (value == 'rename') onRename();
              if (value == 'delete') onDelete();
              if (value == 'add') onAddStocks();
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'add', child: Text('Add Stocks')),
              PopupMenuItem(value: 'rename', child: Text('Rename Watchlist')),
              PopupMenuItem(value: 'delete', child: Text('Delete Watchlist')),
            ],
          ),
        ],
      ),
    );
  }
}

class _WatchlistNameDialog extends StatefulWidget {
  const _WatchlistNameDialog({
    required this.existing,
    required this.onSubmit,
  });

  final Watchlist? existing;
  final Future<String?> Function(String name) onSubmit;

  @override
  State<_WatchlistNameDialog> createState() => _WatchlistNameDialogState();
}

class _WatchlistNameDialogState extends State<_WatchlistNameDialog> {
  late final TextEditingController _textController;
  String? _inlineError;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _textController = TextEditingController(text: widget.existing?.name ?? '');
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    setState(() => _isSubmitting = true);
    final error = await widget.onSubmit(_textController.text);
    if (!mounted) return;
    if (error != null) {
      setState(() {
        _inlineError = error;
        _isSubmitting = false;
      });
      return;
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final isCreate = widget.existing == null;
    return AlertDialog(
      title: Text(isCreate ? 'New Watchlist' : 'Rename Watchlist'),
      content: TextField(
        controller: _textController,
        autofocus: true,
        maxLength: AppConstants.maxWatchlistNameLength,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => _submit(),
        decoration: InputDecoration(
          labelText: 'Watchlist Name',
          hintText: 'e.g. Banking Leaders',
          errorText: _inlineError,
          border: const OutlineInputBorder(),
        ),
        onChanged: (_) {
          if (_inlineError != null) {
            setState(() => _inlineError = null);
          }
        },
      ),
      actions: [
        TextButton(
          onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _isSubmitting ? null : _submit,
          child: Text(isCreate ? 'Create' : 'Save'),
        ),
      ],
    );
  }
}
