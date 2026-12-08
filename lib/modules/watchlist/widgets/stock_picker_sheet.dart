import 'package:flutter/material.dart';

import '../../../core/constants/stock_catalog.dart';
import '../../../core/extensions/decimal_extensions.dart';

/// Multi-select bottom sheet to add stocks from the 10-stock catalog.
class StockPickerSheet extends StatefulWidget {
  const StockPickerSheet({
    super.key,
    required this.watchlistName,
    required this.existingSymbols,
  });

  final String watchlistName;
  final Set<String> existingSymbols;

  static Future<List<String>?> show(
    BuildContext context, {
    required String watchlistName,
    required Set<String> existingSymbols,
  }) {
    return showModalBottomSheet<List<String>>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => StockPickerSheet(
        watchlistName: watchlistName,
        existingSymbols: existingSymbols,
      ),
    );
  }

  @override
  State<StockPickerSheet> createState() => _StockPickerSheetState();
}

class _StockPickerSheetState extends State<StockPickerSheet> {
  final Set<String> _selected = <String>{};

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final stocks = StockCatalog.stocks;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.72,
      minChildSize: 0.45,
      maxChildSize: 0.92,
      builder: (context, scrollController) {
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Add Stocks',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          'To ${widget.watchlistName}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  FilledButton(
                    onPressed: _selected.isEmpty
                        ? null
                        : () => Navigator.of(context).pop(_selected.toList()),
                    child: Text(
                      _selected.isEmpty
                          ? 'Add'
                          : 'Add (${_selected.length})',
                    ),
                  ),
                ],
              ),
            ),
            const Divider(),
            Expanded(
              child: ListView.separated(
                controller: scrollController,
                itemCount: stocks.length,
                separatorBuilder: (_, _) => const Divider(),
                itemBuilder: (context, index) {
                  final stock = stocks[index];
                  final alreadyAdded =
                      widget.existingSymbols.contains(stock.symbol);
                  final isChecked =
                      alreadyAdded || _selected.contains(stock.symbol);

                  return CheckboxListTile(
                    value: isChecked,
                    enabled: !alreadyAdded,
                    onChanged: alreadyAdded
                        ? null
                        : (checked) {
                            setState(() {
                              if (checked == true) {
                                _selected.add(stock.symbol);
                              } else {
                                _selected.remove(stock.symbol);
                              }
                            });
                          },
                    title: Row(
                      children: [
                        Text(
                          stock.symbol,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (alreadyAdded)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              'Added',
                              style: theme.textTheme.labelSmall,
                            ),
                          ),
                      ],
                    ),
                    subtitle: Text(
                      '${stock.name} • Base ${stock.basePrice.toInr()}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}
