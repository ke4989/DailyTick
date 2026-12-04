import 'package:habitdone/domain/home_board.dart';

/// Sections of the ordinary, already filtered visible collection. Storage is
/// supplied separately by HomeBody and never contributes to these headings.
class HomeSections<T> {
  HomeSections(Iterable<T> ordinary, HomeBucket Function(T) bucketOf) {
    for (final item in ordinary) {
      items(bucketOf(item)).add(item);
    }
  }

  final _open = <T>[], _done = <T>[], _ended = <T>[];

  List<T> items(HomeBucket bucket) => switch (bucket) {
    HomeBucket.open => _open,
    HomeBucket.doneToday => _done,
    HomeBucket.ended => _ended,
  };

  String? title(HomeBucket bucket) {
    if (bucket == HomeBucket.open || items(bucket).isEmpty) return null;
    return bucket == HomeBucket.doneToday ? '已完成' : '已结束';
  }
}
