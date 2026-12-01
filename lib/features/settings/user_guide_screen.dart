import 'package:flutter/material.dart';
import 'package:money_manager_app/shared/theme/app_colors.dart';

class UserGuideScreen extends StatelessWidget {
  const UserGuideScreen({super.key});

  static const _sections = [
    (
      icon: Icons.account_balance_wallet_outlined,
      title: 'Đặt số dư ban đầu',
      steps: [
        'Trong Cài đặt, bấm Sửa cạnh Số dư ban đầu, nhập số tiền bạn đang có và bấm Lưu thay đổi.',
        'Tổng quan hiển thị số dư hiện tại và các giao dịch gần đây.',
      ],
    ),
    (
      icon: Icons.edit_note_outlined,
      title: 'Ghi một khoản thu hoặc chi',
      steps: [
        'Bấm Ghi thu chi, chọn Chi tiêu hoặc Thu nhập rồi nhập số tiền.',
        'Chọn ngày và danh mục, thêm ghi chú nếu cần, sau đó bấm Lưu giao dịch.',
      ],
    ),
    (
      icon: Icons.receipt_long_outlined,
      title: 'Tìm và sửa giao dịch',
      steps: [
        'Trong Lịch sử, dùng hai mũi tên để chuyển ngày hoặc chạm vào ngày ở giữa để mở lịch.',
        'Tìm theo tên, số tiền hoặc ghi chú và kết hợp với các bộ lọc có sẵn.',
        'Chạm vào giao dịch để sửa số tiền, tên hoặc ghi chú. Sau khi xóa, bấm Hoàn tác trên thông báo để lấy lại giao dịch.',
      ],
    ),
    (
      icon: Icons.bar_chart_outlined,
      title: 'Xem báo cáo theo kỳ',
      steps: [
        'Mở Báo cáo và chọn Ngày, Tháng hoặc Khoảng ngày để xem tổng thu, tổng chi, chênh lệch và chi theo danh mục.',
        'Các nút Xuất báo cáo PDF và Chia sẻ hiện chỉ hiện thông báo.',
      ],
    ),
    (
      icon: Icons.category_outlined,
      title: 'Thêm danh mục',
      steps: [
        'Trong Cài đặt, chọn Danh mục Chi hoặc Danh mục Thu rồi bấm Thêm danh mục mới.',
        'Nhập tên và bấm Thêm. Danh mục sẽ có trong màn Ghi thu chi của loại tương ứng.',
      ],
    ),
    (
      icon: Icons.savings_outlined,
      title: 'Đặt ngân sách theo danh mục',
      steps: [
        'Trong Cài đặt, mở Ngân sách theo danh mục. Chọn Riêng tháng này hoặc Lặp mỗi tháng rồi nhập hạn mức.',
        'Hạn mức riêng được ưu tiên trong tháng đó. Màn ghi chi hiển thị số tiền còn lại hoặc số tiền vượt hạn mức.',
      ],
    ),
    (
      icon: Icons.storage_outlined,
      title: 'Sao lưu và khôi phục',
      steps: [
        'App lưu giao dịch, số dư ban đầu và danh mục tự tạo trên thiết bị. Đóng rồi mở lại app vẫn giữ dữ liệu.',
        'Vào Cài đặt → Sao lưu và khôi phục để xuất tệp JSON. Khôi phục từ tệp sẽ thay toàn bộ sổ hiện tại sau khi bạn xác nhận.',
      ],
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Hướng dẫn sử dụng')),
      body: SafeArea(
        top: false,
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          itemCount: _sections.length,
          separatorBuilder: (context, index) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final section = _sections[index];
            return DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(section.icon, color: AppColors.primary, size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Semantics(
                            header: true,
                            child: Text(
                              section.title,
                              style: theme.textTheme.titleMedium,
                            ),
                          ),
                        ),
                      ],
                    ),
                    for (final step in section.steps)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(step, style: theme.textTheme.bodyMedium),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
