# Tài liệu Nghiên cứu & Định hướng Nâng cấp `Money-Manager-App`

Thư mục `docs/` lưu trữ kết quả phân tích kỹ thuật (REA) các ứng dụng quản lý chi tiêu tham khảo cùng danh sách ý tưởng nâng cấp cho các phiên bản tiếp theo của **Sổ Thu Chi (`Money-Manager-App`)**.

## Danh mục tài liệu

- [rea-competitor-analysis.md](./rea-competitor-analysis.md) — Phân tích REA tĩnh đối chiếu 3 ứng dụng (`Wallet` by BudgetBakers, `Money Manager` by Realbyte, `Money Manager` by Freeman) kèm bảng tổng hợp điểm giao thoa và Evidence IDs.
- [future-upgrade-roadmap.md](./future-upgrade-roadmap.md) — Backlog nâng cấp đề xuất cho các bản cập nhật tương lai (tự động bắt thông báo/SMS, máy tính trong bàn phím, chu kỳ tháng tùy chỉnh, đa sổ / chia tiền AA, nhập sao kê & đồng bộ đám mây).

## Hiện trạng đã hoàn thành (Phase 1–4)

- **Phase 1**: Lịch tháng tùy chọn ngày bắt đầu tuần (Thứ 2 / Chủ nhật), ẩn số dư ngoài Tổng quan, đổi bảng màu theme / Dark mode / cỡ chữ, xuất CSV chuẩn RFC-4180 có UTF-8 BOM, và Vườn tích xu (`LuckyGarden`).
- **Phase 2**: Đa tiền tệ (12 đồng tiền khởi tạo), bảng tỷ giá quy đổi tùy chỉnh, chuyển khoản khác tiền tệ, snapshot gốc tránh lệch tỷ giá khi đổi qua lại, `AppLogger` + `LogViewerScreen`, xóa toàn bộ dữ liệu.
- **Phase 3**: Khóa PIN 4–6 số (SHA-256 + salt lưu Hive tách khỏi JSON backup), mở khóa sinh trắc học (`USE_BIOMETRIC`), `AppLockGate`, nhắc ghi chép hàng ngày, nhắc khoản định kỳ, và thanh thông báo ghim lối tắt (`NotificationActionReceiver`).
- **Phase 4**: Home Widget Android dùng Jetpack Glance (`BalanceWidget`, `DetailsStatisticsWidget`, `IncomeExpenditureAddWidget`) đồng bộ tức thì qua `WidgetSyncService`.
