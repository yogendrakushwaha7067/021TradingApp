import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../data/services/market_feed_service.dart';
import 'change_text.dart';
import 'flash_price.dart';

/// Combined live LTP + change/percent cell bound strictly to one [symbol].
class PriceCell extends StatelessWidget {
  const PriceCell({
    super.key,
    required this.symbol,
    this.crossAxisAlignment = CrossAxisAlignment.end,
  });

  final String symbol;
  final CrossAxisAlignment crossAxisAlignment;

  @override
  Widget build(BuildContext context) {
    final feed = Get.find<MarketFeedService>();
    final quoteRx = feed.quoteOf(symbol);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: crossAxisAlignment,
      children: [
        FlashPrice(symbol: symbol),
        const SizedBox(height: 2),
        Obx(() {
          final q = quoteRx.value;
          return ChangeText(
            change: q.change,
            changePercent: q.changePercent,
          );
        }),
      ],
    );
  }
}
