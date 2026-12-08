import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../models/enums.dart';
import '../../../widgets/empty_state.dart';
import 'holdings_controller.dart';
import 'widgets/holding_row.dart';
import 'widgets/holdings_summary_card.dart';

class HoldingsView extends GetView<HoldingsController> {
  const HoldingsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final holdings = controller.sortedHoldings;
      if (holdings.isEmpty) {
        return EmptyState(
          icon: Icons.pie_chart_outline,
          title: 'No holdings yet',
          message:
              'Buy stocks from Watchlist or Live Prices to track real-time P&L here.',
          actionLabel: 'Explore stocks',
          onAction: controller.exploreStocks,
        );
      }

      return Column(
        children: [
          HoldingsSummaryCard(controller: controller),
          _SortBar(controller: controller),
          const Divider(),
          Expanded(
            child: NotificationListener<ScrollNotification>(
              onNotification: (notification) {
                if (notification is ScrollStartNotification) {
                  controller.setUserScrolling(true);
                } else if (notification is ScrollEndNotification) {
                  controller.setUserScrolling(false);
                }
                return false;
              },
              child: ListView.separated(
                itemCount: holdings.length,
                separatorBuilder: (_, _) => const Divider(),
                itemBuilder: (context, index) {
                  final holding = holdings[index];
                  return HoldingRow(
                    key: ValueKey(holding.symbol),
                    holding: holding,
                    onTap: () => controller.openOrderTicket(holding.symbol),
                  );
                },
              ),
            ),
          ),
        ],
      );
    });
  }
}

class _SortBar extends StatelessWidget {
  const _SortBar({required this.controller});

  final HoldingsController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 2, 12, 8),
      child: Obx(() {
        final activeSort = controller.sortBy.value;
        final asc = controller.sortAscending.value;

        return Row(
          children: [
            Text(
              'Sort:',
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _SortChip(
                      label: 'P&L',
                      selected: activeSort == HoldingsSortBy.pnl,
                      ascending: asc,
                      onTap: () => controller.setSortBy(HoldingsSortBy.pnl),
                    ),
                    const SizedBox(width: 6),
                    _SortChip(
                      label: 'Value',
                      selected: activeSort == HoldingsSortBy.currentValue,
                      ascending: asc,
                      onTap: () =>
                          controller.setSortBy(HoldingsSortBy.currentValue),
                    ),
                    const SizedBox(width: 6),
                    _SortChip(
                      label: 'Symbol',
                      selected: activeSort == HoldingsSortBy.symbol,
                      ascending: asc,
                      onTap: () => controller.setSortBy(HoldingsSortBy.symbol),
                    ),
                  ],
                ),
              ),
            ),
            IconButton(
              tooltip: asc ? 'Ascending' : 'Descending',
              visualDensity: VisualDensity.compact,
              onPressed: controller.toggleDirection,
              icon: Icon(
                asc ? Icons.arrow_upward : Icons.arrow_downward,
                size: 18,
              ),
            ),
          ],
        );
      }),
    );
  }
}

class _SortChip extends StatelessWidget {
  const _SortChip({
    required this.label,
    required this.selected,
    required this.ascending,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool ascending;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      visualDensity: VisualDensity.compact,
      onSelected: (_) => onTap(),
    );
  }
}
