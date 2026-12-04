/// Calendar counts follow the stored note day, independent of calendar browsing.
class NoteCounts {
  const NoteCounts({
    required this.total,
    required this.month,
    required this.year,
  });
  final int total, month, year;

  factory NoteCounts.from(Iterable<String> dayKeys, DateTime today) {
    final monthKey = '${today.year}-${today.month.toString().padLeft(2, '0')}-';
    final yearKey = '${today.year}-';
    var total = 0, month = 0, year = 0;
    for (final key in dayKeys) {
      total++;
      if (key.startsWith(yearKey)) year++;
      if (key.startsWith(monthKey)) month++;
    }
    return NoteCounts(total: total, month: month, year: year);
  }
}
