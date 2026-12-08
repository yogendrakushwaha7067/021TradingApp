import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/theme/app_theme.dart';
import '../../core/constants/app_constants.dart';
import '../../core/extensions/decimal_extensions.dart';
import '../../data/services/market_feed_service.dart';
import '../../models/enums.dart';
import '../../models/quote.dart';

/// Isolated live price widget with a 400ms green/red flash on tick changes.
///
/// Subscribes only to [MarketFeedService.quoteOf(symbol)] so parent lists
/// never rebuild on ticks. Uses tabular figures to avoid horizontal digit jump.
class FlashPrice extends StatefulWidget {
  const FlashPrice({
    super.key,
    required this.symbol,
    this.style,
    this.padding = const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
  });

  final String symbol;
  final TextStyle? style;
  final EdgeInsetsGeometry padding;

  @override
  State<FlashPrice> createState() => _FlashPriceState();
}

class _FlashPriceState extends State<FlashPrice>
    with SingleTickerProviderStateMixin {
  late final AnimationController _flashController;
  late final MarketFeedService _feed;
  late Rx<Quote> _quoteRx;
  Worker? _worker;
  PriceDirection _flashDirection = PriceDirection.none;
  int _lastSequence = 0;

  @override
  void initState() {
    super.initState();
    _feed = Get.find<MarketFeedService>();
    _flashController = AnimationController(
      vsync: this,
      duration: AppConstants.flashDuration,
    );
    _bindSymbol(widget.symbol);
  }

  @override
  void didUpdateWidget(covariant FlashPrice oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.symbol != widget.symbol) {
      _flashController.reset();
      _flashDirection = PriceDirection.none;
      _bindSymbol(widget.symbol);
    }
  }

  void _bindSymbol(String symbol) {
    _worker?.dispose();
    _quoteRx = _feed.quoteOf(symbol);
    _lastSequence = _quoteRx.value.sequence;
    _worker = ever<Quote>(_quoteRx, _onQuoteChanged);
  }

  void _onQuoteChanged(Quote quote) {
    if (!mounted) return;
    if (quote.sequence <= _lastSequence) return;
    _lastSequence = quote.sequence;

    if (quote.lastDirection == PriceDirection.none) return;
    _flashDirection = quote.lastDirection;
    _flashController.forward(from: 0);
  }

  @override
  void dispose() {
    _worker?.dispose();
    _flashController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tradingColors = TradingColors.of(context);
    final baseStyle = (widget.style ??
            Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ) ??
            const TextStyle(fontSize: 15, fontWeight: FontWeight.w600))
        .merge(AppTheme.tabularNumberStyle);

    return AnimatedBuilder(
      animation: _flashController,
      builder: (context, child) {
        final Color? targetFlash;
        if (_flashDirection == PriceDirection.up) {
          targetFlash = tradingColors.gainSurface;
        } else if (_flashDirection == PriceDirection.down) {
          targetFlash = tradingColors.lossSurface;
        } else {
          targetFlash = null;
        }

        final bgColor = targetFlash == null || !_flashController.isAnimating
            ? Colors.transparent
            : Color.lerp(
                  targetFlash,
                  Colors.transparent,
                  Curves.easeOut.transform(_flashController.value),
                ) ??
                Colors.transparent;

        return DecoratedBox(
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(4),
          ),
          child: Padding(
            padding: widget.padding,
            child: child,
          ),
        );
      },
      child: Obx(() {
        final quote = _quoteRx.value;
        return Text(
          quote.ltp.toInr(),
          maxLines: 1,
          softWrap: false,
          overflow: TextOverflow.ellipsis,
          style: baseStyle,
        );
      }),
    );
  }
}
