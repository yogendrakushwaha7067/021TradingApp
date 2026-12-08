import 'package:decimal/decimal.dart';

import '../utils/formatters.dart';

extension DecimalDisplayX on Decimal {
  String toInr({bool showPlusSign = false}) =>
      AppFormatters.formatInr(this, showPlusSign: showPlusSign);

  String toPriceString() => AppFormatters.formatDecimalIndian(this);

  String toSignedChange() => AppFormatters.formatSignedChange(this);

  String toPercentString({bool showPlusSign = true}) =>
      AppFormatters.formatPercent(this, showPlusSign: showPlusSign);
}
