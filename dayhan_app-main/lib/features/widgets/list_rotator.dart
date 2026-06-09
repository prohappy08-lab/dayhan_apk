import '/features/views.dart'; // Импортируй сюда свою модель Product

List<Product> getRotatedList(List<Product> products, int userInterval) {
  final now = DateTime.now();
  List<Product> sorted = List.from(products);

  sorted.sort((a, b) {
    DateTime timeA = _calculateVirtualDate(a.createdAt, userInterval, now);
    DateTime timeB = _calculateVirtualDate(b.createdAt, userInterval, now);

    // Сравниваем виртуальные даты: чем "свежее" дата, тем выше товар
    return timeB.compareTo(timeA);
  });
  return sorted;
}

DateTime _calculateVirtualDate(DateTime start, int interval, DateTime now) {
  // Вычисляем разницу в днях
  int daysPassed = now.difference(start).inDays;

  // Если товар создан сегодня или в будущем, оставляем как есть
  if (daysPassed <= 0) return start;

  // Вычисляем количество полных циклов (например, по 5 дней)
  int cycles = daysPassed ~/ interval;

  // Возвращаем "виртуальную" дату: дата создания + (кол-во циклов * интервал)
  return start.add(Duration(days: cycles * interval));
}