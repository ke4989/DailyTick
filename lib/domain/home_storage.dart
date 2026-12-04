import 'package:habitdone/domain/home_board.dart';

/// Headers are drop slots as well, so an empty/collapsed area remains usable.
class HomeSlot {
  const HomeSlot({
    this.uuid,
    required this.stored,
    this.bucket = HomeBucket.open,
  });
  final String? uuid;
  final bool stored;
  final HomeBucket bucket;
}

class HomeDrop {
  const HomeDrop(
    this.uuid,
    this.stored,
    this.section,
    this.from,
    this.to, {
    required this.transfer,
  });
  final String uuid;
  final bool stored, transfer;
  final List<String> section;
  final int from, to;
}

HomeDrop? planHomeDrop(
  List<HomeSlot> slots,
  int from,
  int to, {
  required bool storageOpen,
}) {
  if (from < 0 || from >= slots.length || to < 0 || to >= slots.length) {
    return null;
  }
  final source = slots[from];
  if (source.uuid == null || (source.stored && !storageOpen)) return null;
  final remaining = [...slots]..removeAt(from);
  final next = to < remaining.length ? remaining[to] : null;
  final previous = to > 0 ? remaining[to - 1] : null;
  // Dropping immediately before the storage title also means "put away".
  final stored = next?.uuid == null && next?.stored == true
      ? true
      : previous?.stored ?? next?.stored ?? false;
  if (stored != source.stored) {
    return HomeDrop(source.uuid!, stored, const [], 0, 0, transfer: true);
  }
  final section = slots
      .where(
        (s) =>
            s.uuid != null &&
            s.stored == source.stored &&
            s.bucket == source.bucket,
      )
      .map((s) => s.uuid!)
      .toList();
  final target = remaining
      .take(to)
      .where(
        (s) =>
            s.uuid != null &&
            s.stored == source.stored &&
            s.bucket == source.bucket,
      )
      .length;
  return HomeDrop(
    source.uuid!,
    stored,
    section,
    section.indexOf(source.uuid!),
    target.clamp(0, section.length - 1),
    transfer: false,
  );
}
