/// Named watchlist containing an ordered list of stock symbols.
class Watchlist {
  const Watchlist({
    required this.id,
    required this.name,
    required this.symbols,
  });

  final String id;
  final String name;
  final List<String> symbols;

  Watchlist copyWith({
    String? id,
    String? name,
    List<String>? symbols,
  }) {
    return Watchlist(
      id: id ?? this.id,
      name: name ?? this.name,
      symbols: symbols ?? List<String>.unmodifiable(this.symbols),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'symbols': symbols,
      };

  static Watchlist? tryFromJson(dynamic raw) {
    if (raw is! Map) return null;
    final json = Map<String, dynamic>.from(raw);
    final id = json['id']?.toString().trim();
    final name = json['name']?.toString().trim();
    if (id == null || id.isEmpty || name == null || name.isEmpty) {
      return null;
    }
    final rawSymbols = json['symbols'];
    final symbols = <String>[];
    if (rawSymbols is List) {
      final seen = <String>{};
      for (final item in rawSymbols) {
        final s = item?.toString().trim();
        if (s != null && s.isNotEmpty && seen.add(s)) {
          symbols.add(s);
        }
      }
    }
    return Watchlist(id: id, name: name, symbols: symbols);
  }

  factory Watchlist.fromJson(Map<String, dynamic> json) {
    final parsed = tryFromJson(json);
    if (parsed == null) {
      throw const FormatException('Invalid Watchlist JSON');
    }
    return parsed;
  }
}
