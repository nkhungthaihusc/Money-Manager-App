import 'package:flutter/material.dart';
import 'package:money_manager_app/shared/theme/app_colors.dart';

class CategoryItem {
  final String id;
  final String name;
  final String subtitle;
  final IconData icon;
  final Color backgroundColor;
  final Color iconColor;
  final bool isExpense;

  const CategoryItem({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.icon,
    required this.backgroundColor,
    required this.iconColor,
    required this.isExpense,
  });

  factory CategoryItem.custom({
    required String id,
    required String name,
    required bool isExpense,
  }) {
    return CategoryItem(
      id: id,
      name: name,
      subtitle: 'Tùy chỉnh cá nhân',
      icon: isExpense ? Icons.category : Icons.savings,
      backgroundColor: isExpense ? AppColors.secondaryFixed : AppColors.tertiaryFixed,
      iconColor: isExpense ? AppColors.secondary : AppColors.tertiary,
      isExpense: isExpense,
    );
  }

  static List<CategoryItem> get defaultExpenseCategories => [
    CategoryItem(
      id: 'food',
      name: 'Ăn uống',
      subtitle: 'Bữa sáng, trưa, tối, cafe, chợ',
      icon: Icons.restaurant,
      backgroundColor: AppColors.secondaryFixed,
      iconColor: AppColors.secondary,
      isExpense: true,
    ),
    CategoryItem(
      id: 'transport',
      name: 'Đi lại',
      subtitle: 'Xăng xe, xe buýt, grab, gửi xe',
      icon: Icons.directions_bus,
      backgroundColor: AppColors.primaryFixed,
      iconColor: AppColors.primary,
      isExpense: true,
    ),
    CategoryItem(
      id: 'shopping',
      name: 'Mua sắm',
      subtitle: 'Quần áo, vật dụng gia đình, cá nhân',
      icon: Icons.shopping_bag,
      backgroundColor: AppColors.surfaceContainerHighest,
      iconColor: AppColors.onSurfaceVariant,
      isExpense: true,
    ),
    CategoryItem(
      id: 'bill',
      name: 'Hóa đơn',
      subtitle: 'Điện, nước, internet, truyền hình',
      icon: Icons.bolt,
      backgroundColor: AppColors.secondaryFixedDim,
      iconColor: AppColors.secondary,
      isExpense: true,
    ),
    CategoryItem(
      id: 'home',
      name: 'Nhà cửa',
      subtitle: 'Tiền thuê nhà, bảo trì, nội thất',
      icon: Icons.home,
      backgroundColor: AppColors.surfaceContainerHigh,
      iconColor: AppColors.primary,
      isExpense: true,
    ),
  ];

  static List<CategoryItem> get defaultIncomeCategories => [
    CategoryItem(
      id: 'salary',
      name: 'Lương',
      subtitle: 'Thu nhập định kỳ hàng tháng',
      icon: Icons.payments,
      backgroundColor: AppColors.tertiaryFixed,
      iconColor: AppColors.tertiary,
      isExpense: false,
    ),
    CategoryItem(
      id: 'side_income',
      name: 'Thu nhập thêm',
      subtitle: 'Làm ngoài giờ, bán hàng online',
      icon: Icons.redeem,
      backgroundColor: AppColors.primaryFixed,
      iconColor: AppColors.primary,
      isExpense: false,
    ),
    CategoryItem(
      id: 'bonus',
      name: 'Tiền thưởng',
      subtitle: 'Thưởng dự án, lễ Tết, quà tặng',
      icon: Icons.hotel_class,
      backgroundColor: AppColors.secondaryFixed,
      iconColor: AppColors.secondary,
      isExpense: false,
    ),
  ];

  static IconData iconFor(
    String categoryName, {
    required bool isExpense,
    List<CategoryItem>? categories,
  }) {
    final normalized = categoryName.trim().toLowerCase();
    final source =
        categories ??
        (isExpense ? defaultExpenseCategories : defaultIncomeCategories);
    for (final item in source) {
      if (item.name.trim().toLowerCase() == normalized) {
        return item.icon;
      }
    }
    return isExpense ? Icons.category : Icons.savings;
  }
}
