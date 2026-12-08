import 'package:decimal/decimal.dart';

import '../../models/stock.dart';

/// Canonical catalog of the 10 supported NSE stocks.
abstract final class StockCatalog {
  static final List<Stock> stocks = List<Stock>.unmodifiable([
    Stock(
      symbol: 'RELIANCE',
      name: 'Reliance Industries Ltd',
      exchange: 'NSE',
      sector: 'Energy',
      basePrice: Decimal.parse('2900.00'),
    ),
    Stock(
      symbol: 'TCS',
      name: 'Tata Consultancy Services',
      exchange: 'NSE',
      sector: 'IT Services',
      basePrice: Decimal.parse('3900.00'),
    ),
    Stock(
      symbol: 'INFY',
      name: 'Infosys Ltd',
      exchange: 'NSE',
      sector: 'IT Services',
      basePrice: Decimal.parse('1500.00'),
    ),
    Stock(
      symbol: 'HDFCBANK',
      name: 'HDFC Bank Ltd',
      exchange: 'NSE',
      sector: 'Banking',
      basePrice: Decimal.parse('1650.00'),
    ),
    Stock(
      symbol: 'ICICIBANK',
      name: 'ICICI Bank Ltd',
      exchange: 'NSE',
      sector: 'Banking',
      basePrice: Decimal.parse('1100.00'),
    ),
    Stock(
      symbol: 'SBIN',
      name: 'State Bank of India',
      exchange: 'NSE',
      sector: 'Banking',
      basePrice: Decimal.parse('800.00'),
    ),
    Stock(
      symbol: 'ITC',
      name: 'ITC Ltd',
      exchange: 'NSE',
      sector: 'FMCG',
      basePrice: Decimal.parse('430.00'),
    ),
    Stock(
      symbol: 'LT',
      name: 'Larsen & Toubro Ltd',
      exchange: 'NSE',
      sector: 'Infrastructure',
      basePrice: Decimal.parse('3500.00'),
    ),
    Stock(
      symbol: 'BHARTIARTL',
      name: 'Bharti Airtel Ltd',
      exchange: 'NSE',
      sector: 'Telecom',
      basePrice: Decimal.parse('1200.00'),
    ),
    Stock(
      symbol: 'AXISBANK',
      name: 'Axis Bank Ltd',
      exchange: 'NSE',
      sector: 'Banking',
      basePrice: Decimal.parse('1100.00'),
    ),
  ]);

  static final Map<String, Stock> _bySymbol = {
    for (final stock in stocks) stock.symbol: stock,
  };

  static final List<String> symbols =
      List<String>.unmodifiable(stocks.map((s) => s.symbol));

  static Stock? bySymbol(String symbol) => _bySymbol[symbol];

  static bool isValidSymbol(String symbol) => _bySymbol.containsKey(symbol);
}
