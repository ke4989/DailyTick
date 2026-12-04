import 'dart:convert';

List<String> decodeHomeOrder(String raw) => raw.isEmpty ? <String>[] : List<String>.from(jsonDecode(raw) as List);

/// Unknown/new habits append; hidden and archived habits retain their slots.
List<String> completeHomeOrder(Iterable<String> stored, Iterable<String> available) {
  final ids = available.toSet();
  return <String>{...stored.where(ids.contains), ...available}.toList();
}

List<T> orderHomeHabits<T>(List<T> items, List<String> order, String? Function(T) uuid) {
  final positions = {for (var i = 0; i < order.length; i++) order[i]: i};
  final original = {for (var i = 0; i < items.length; i++) items[i]: i};
  return [...items]..sort((a, b) {
    final rank = (positions[uuid(a)] ?? order.length).compareTo(positions[uuid(b)] ?? order.length);
    return rank != 0 ? rank : original[a]!.compareTo(original[b]!);
  });
}

/// Reorder only the shown section; filtered-out entries do not move.
List<String> reorderHomeSubset(List<String> all, List<String> visible, int from, int to) {
  final next = [...visible];
  next.insert(to, next.removeAt(from));
  final shown = visible.toSet();
  var cursor = 0;
  return [for (final id in all) shown.contains(id) ? next[cursor++] : id];
}
