import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../app/theme/app_theme.dart';
import '../../core/constants/stock_catalog.dart';
import '../../core/extensions/decimal_extensions.dart';
import '../../core/utils/formatters.dart';
import '../../models/enums.dart';
import '../../widgets/change_text.dart';
import '../../widgets/flash_price.dart';
import 'order_ticket_controller.dart';

class OrderTicketView extends GetView<OrderTicketController> {
  const OrderTicketView({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tradingColors = TradingColors.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Place Market Order'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _StockSelectorCard(controller: controller),
                    const SizedBox(height: 14),
                    _SideToggle(controller: controller),
                    const SizedBox(height: 16),
                    _QuantityInputCard(controller: controller),
                    const SizedBox(height: 14),
                    _AccountSummaryCard(controller: controller),
                  ],
                ),
              ),
            ),
            const Divider(),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Obx(() {
                final isBuy = controller.side.value == OrderSide.buy;
                final isSubmitting = controller.isSubmitting.value;
                final error = controller.validationError;
                final canSubmit = !isSubmitting && error == null;

                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Estimated Value',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        Text(
                          controller.projectedOrderValue.toInr(),
                          style: theme.textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700)
                              .merge(AppTheme.tabularNumberStyle),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 48,
                      child: FilledButton(
                        onPressed: canSubmit ? controller.submitOrder : null,
                        style: FilledButton.styleFrom(
                          backgroundColor: isBuy
                              ? tradingColors.gain
                              : tradingColors.loss,
                          foregroundColor: Colors.white,
                        ),
                        child: isSubmitting
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(
                                '${isBuy ? 'BUY' : 'SELL'} ${controller.selectedSymbol.value}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.5,
                                ),
                              ),
                      ),
                    ),
                  ],
                );
              }),
            ),
          ],
        ),
      ),
    );
  }
}

class _StockSelectorCard extends StatelessWidget {
  const _StockSelectorCard({required this.controller});

  final OrderTicketController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Obx(() {
          final symbol = controller.selectedSymbol.value;
          final stock = StockCatalog.bySymbol(symbol)!;
          final quote = controller.feed.quoteOf(symbol).value;

          return Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: symbol,
                        isDense: true,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                        items: StockCatalog.stocks.map((s) {
                          return DropdownMenuItem<String>(
                            value: s.symbol,
                            child: Text(s.symbol),
                          );
                        }).toList(),
                        onChanged: (next) {
                          if (next != null) controller.selectSymbol(next);
                        },
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${stock.name} • ${stock.exchange}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  FlashPrice(
                    key: ValueKey('ticket_flash_$symbol'),
                    symbol: symbol,
                  ),
                  const SizedBox(height: 2),
                  ChangeText(
                    change: quote.change,
                    changePercent: quote.changePercent,
                  ),
                ],
              ),
            ],
          );
        }),
      ),
    );
  }
}

class _SideToggle extends StatelessWidget {
  const _SideToggle({required this.controller});

  final OrderTicketController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final current = controller.side.value;
      return SegmentedButton<OrderSide>(
        segments: const [
          ButtonSegment(
            value: OrderSide.buy,
            label: Text('BUY'),
            icon: Icon(Icons.trending_up),
          ),
          ButtonSegment(
            value: OrderSide.sell,
            label: Text('SELL'),
            icon: Icon(Icons.trending_down),
          ),
        ],
        selected: {current},
        onSelectionChanged: (selection) {
          controller.setSide(selection.first);
        },
      );
    });
  }
}

class _QuantityInputCard extends StatelessWidget {
  const _QuantityInputCard({required this.controller});

  final OrderTicketController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Quantity (MARKET)',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  'Executes at live LTP',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Obx(() {
              final error = controller.validationError;
              return TextField(
                controller: controller.quantityController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                onChanged: controller.onQuantityChanged,
                decoration: InputDecoration(
                  labelText: 'Shares',
                  hintText: 'Enter whole number quantity',
                  border: const OutlineInputBorder(),
                  errorText: error,
                  suffixIcon: controller.rawQuantity.value.isNotEmpty
                      ? IconButton(
                          tooltip: 'Clear',
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            controller.quantityController.clear();
                            controller.onQuantityChanged('');
                          },
                        )
                      : null,
                ),
              );
            }),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [1, 5, 10, 25, 100].map((qty) {
                return ActionChip(
                  label: Text('+$qty'),
                  visualDensity: VisualDensity.compact,
                  onPressed: () {
                    final current = controller.parsedQuantity ?? 0;
                    controller.setQuickQuantity(current + qty);
                  },
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}

class _AccountSummaryCard extends StatelessWidget {
  const _AccountSummaryCard({required this.controller});

  final OrderTicketController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Obx(() {
          final balance = controller.walletRepo.balance.value;
          final symbol = controller.selectedSymbol.value;
          final heldQty = controller.holdingsRepo.heldQuantity(symbol);
          final holding = controller.holdingsRepo.holdingFor(symbol);

          return Column(
            children: [
              _SummaryRow(
                label: 'Available Balance',
                value: balance.toInr(),
                theme: theme,
              ),
              const SizedBox(height: 8),
              _SummaryRow(
                label: 'Held Quantity ($symbol)',
                value: '${AppFormatters.formatQuantity(heldQty)} shares',
                theme: theme,
              ),
              if (holding != null) ...[
                const SizedBox(height: 8),
                _SummaryRow(
                  label: 'Avg. Cost',
                  value: holding.avgCost.toInr(),
                  theme: theme,
                ),
              ],
            ],
          );
        }),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    required this.theme,
  });

  final String label;
  final String value;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        Text(
          value,
          style: theme.textTheme.bodyMedium
              ?.copyWith(fontWeight: FontWeight.w600)
              .merge(AppTheme.tabularNumberStyle),
        ),
      ],
    );
  }
}
