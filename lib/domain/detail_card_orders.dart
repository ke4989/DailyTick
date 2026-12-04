import 'dart:convert';

/// Provisional order. Original card order was not recovered.
/// Global defaults are inherited by habits without an independent card order.
const List<String> defaultCardOrder = [
  'milestone',
  'period',
  'week',
  'month',
  'year',
  'notes',
];

List<String> normalizeCardOrder(String? raw) {
  final seen = <String>[];
  for (final part in (raw ?? '').split(',')) {
    final id = part.trim();
    if (defaultCardOrder.contains(id) && !seen.contains(id)) {
      seen.add(id);
    }
  }
  for (final id in defaultCardOrder) {
    if (!seen.contains(id)) {
      seen.add(id);
    }
  }
  return seen;
}

String serializeCardOrder(List<String> ids) {
  return normalizeCardOrder(ids.join(',')).join(',');
}

/// Shares the existing Preferences.cardOrder TEXT column with its legacy CSV.
/// No schema or cipher migration is needed to read an existing installation.
class DetailCardOrders {
  const DetailCardOrders({
    this.globalOrder = '',
    this.unified = true,
    this.byHabit = const {},
  });

  final String globalOrder;
  final bool unified;
  final Map<String, String> byHabit;

  List<String> orderFor(String uuid) =>
      normalizeCardOrder(unified ? globalOrder : byHabit[uuid] ?? globalOrder);

  DetailCardOrders copyWith({
    String? globalOrder,
    bool? unified,
    Map<String, String>? byHabit,
  }) => DetailCardOrders(
    globalOrder: globalOrder ?? this.globalOrder,
    unified: unified ?? this.unified,
    byHabit: byHabit ?? this.byHabit,
  );

  String encode() => unified && byHabit.isEmpty
      ? globalOrder
      : jsonEncode({
          'global': globalOrder,
          'unified': unified,
          'byHabit': byHabit,
        });

  factory DetailCardOrders.decode(String raw) {
    if (!raw.trimLeft().startsWith('{')) {
      return DetailCardOrders(globalOrder: raw);
    }
    final Object? json;
    try {
      json = jsonDecode(raw);
    } on FormatException {
      return const DetailCardOrders();
    }
    if (json is! Map) return const DetailCardOrders();
    final records = json['byHabit'];
    return DetailCardOrders(
      globalOrder: json['global'] is String ? json['global'] as String : '',
      unified: json['unified'] != false,
      byHabit: records is Map
          ? {
              for (final entry in records.entries)
                if (entry.key is String && entry.value is String)
                  entry.key as String: entry.value as String,
            }
          : const {},
    );
  }
}
