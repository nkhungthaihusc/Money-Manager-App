class CategoryBudget {
  const CategoryBudget({
    required this.categoryId,
    required this.limit,
    this.month,
    this.currencyCode = 'VND',
  });

  final String categoryId;
  final int limit;
  // Null repeats every month. A specific month overrides the recurring limit.
  final DateTime? month;
  final String currencyCode;

  String get key =>
      '${Uri.encodeComponent(categoryId)}/${month == null ? 'recurring' : '${month!.year}-${month!.month}'}';
}
