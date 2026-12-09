# Lộ trình Ý tưởng Nâng cấp Tương lai (`Money-Manager-App`)

Tài liệu này tổng hợp các tính năng tiềm năng rút ra từ nghiên cứu REA (xem [rea-competitor-analysis.md](./rea-competitor-analysis.md)) **chưa nằm trong phạm vi Phase 1–4**, được phân nhóm để ưu tiên cho các đợt cập nhật ứng dụng tiếp theo.

---

## Đợt 1 — Tốc độ nhập liệu & Tự động hóa ghi chép (ROI cao nhất)

### 1.1. Máy tính tích hợp trên bàn phím số tiền + "Lưu & nhập tiếp"
- **Tham khảo**: Realbyte (`ui.inputUi.calc.Calc`, `InputSaveContinue`), Freeman (`builtin_calculator`).
- **Phạm vi đề xuất**:
  - Thêm hàng phím `+ − × ÷ =` trong `AddTransactionScreen` để cộng trừ nhiều món ngay khi đi chợ/chia bill mà không phải chuyển app.
  - Thêm nút **Lưu & nhập tiếp** giữ nguyên màn hình và ví đang chọn để nhập liên tục nhiều hóa đơn.
  - Thêm **Mẫu giao dịch (Bookmark / Templates)** cho các khoản lặp lại hay dùng (ví dụ: Cà phê sáng 25k, Gửi xe 5k).
  - Tùy chọn bật/tắt âm thanh phản hồi nhẹ khi bấm phím/lưu giao dịch.

### 1.2. Tự động bắt thông báo biến động số dư / SMS ngân hàng (Hàng đợi chờ xác nhận)
- **Tham khảo**: Freeman (`MoneyNotificationListenerService`, `notification_bookkeeping_pending_tasks`), Wallet (`PayAndTrackNotificationListenerService`), Realbyte (`ConfigSms`).
- **Phạm vi đề xuất**:
  - Dịch vụ Android `NotificationListenerService` (opt-in, xin quyền `BIND_NOTIFICATION_LISTENER_SERVICE`) lọc thông báo từ các app ngân hàng/ví điện tử Việt Nam phổ biến.
  - Phân tích số tiền, loại thu/chi, nội dung bằng bộ parser regex offline và đưa vào danh sách **Chờ xác nhận** ngay trên trang `Tổng quan` (tránh ghi nhầm giao dịch rác).
  - **Quy tắc tự động (Magic Rules)**: người dùng cấu hình rule *"nếu nội dung chứa Grab → tự gán danh mục Đi lại & ví Momo"*.

---

## Đợt 2 — Chu kỳ tài chính & Kế toán chuyên sâu

### 2.1. Chu kỳ tháng tùy chỉnh (Ngày nhận lương) & Kết chuyển số dư (`Carry-over`)
- **Tham khảo**: Realbyte (`ConfigMonthStartDayEdit`, `ConfigSetCarryOver`).
- **Phạm vi đề xuất**:
  - Thêm cài đặt `monthStartDay` (`1..28`, mặc định `1`) trong `AppPreferences`.
  - Thêm tùy chọn **Carry-over** cộng dồn phần dư của chu kỳ tháng trước vào ngân sách/số dư đầu kỳ chu kỳ mới.
  - Áp dụng đồng bộ trên `OverviewScreen`, `ReportScreen`, `HistoryScreen` và `CategoryBudgetsScreen`.

### 2.2. Thẻ tín dụng & Loại trừ ví khỏi tổng tài sản
- **Tham khảo**: Realbyte (`ConfigCardUsageActivity`, `ConfigSetCardTiming`), Freeman (`not_include_in_total_balance`).
- **Phạm vi đề xuất**:
  - Cho `WalletType.creditCard` thêm cấu hình `statementDay` (ngày chốt sao kê), `dueDay` (ngày hạn thanh toán), `creditLimit` (hạn mức thẻ).
  - Thêm cờ `excludeFromTotalBalance` trên `Wallet` để tách riêng các quỹ giữ hộ hoặc thẻ chưa tất toán khỏi tổng số dư chung.

### 2.3. Chia kỳ trả góp (`Installment`) & Tách giao dịch (`SplitTransaction`)
- **Tham khảo**: Realbyte (`ui.inputUi.Installment`), Wallet (`SplitTransactionActivity`).
- **Phạm vi đề xuất**:
  - Khi nhập khoản chi lớn, cho phép chọn chia thành `N` kỳ trả góp hàng tháng (tự sinh lịch `RecurringItem` giới hạn `N` kỳ).
  - Hỗ trợ 1 hóa đơn tách thành nhiều dòng danh mục khác nhau (ví dụ hóa đơn siêu thị tách ra `Ăn uống` + `Gia dụng`) nhưng vẫn nhóm chung 1 chứng từ.

---

## Đợt 3 — Mở rộng phân loại, Quỹ mục tiêu & Đính kèm hóa đơn

### 3.1. Danh mục 2 cấp (Cha–Con) & Tag đa chiều
- **Tham khảo**: Realbyte (`ConfigMainCategoryList`, `ConfigSubCategoryList`, `ConfigTag`), Wallet (`LabelPickerActivity`).
- **Phạm vi đề xuất**:
  - Thêm `parentId` tùy chọn cho `CategoryItem` và trường `tags: List<String>` trên `TransactionItem` (ví dụ `#du-lich-da-lat`, `#cong-tac`, `#hoan-tien`) để lọc báo cáo xuyên danh mục.

### 3.2. Mục tiêu tiết kiệm (`Savings Goals`) & Ảnh hóa đơn
- **Tham khảo**: Wallet (`modules.goals`, `ReceiptViewActivity`).
- **Phạm vi đề xuất**:
  - Tạo quỹ mục tiêu (Mua xe, Quỹ dự phòng, Du lịch...) gắn đích số tiền, hạn hoàn thành và lịch sử nạp/rút liên kết ví.
  - Đính kèm ảnh chụp hóa đơn lưu trong thư mục riêng của app (nén nhẹ, tùy chọn có/không kèm trong bản sao lưu).

---

## Đợt 4 — Đa sổ, Chia tiền nhóm (AA), Import sao kê & Cloud Backup

### 4.1. Đa sổ thu chi & Sổ chia tiền nhóm (AA Cashbook)
- **Tham khảo**: Freeman (`cashbook.md`, `aa-cashbook.md`, `aa_smart_settlement`).
- **Phạm vi đề xuất**:
  - Hỗ trợ nhiều `Book` / sổ độc lập (Cá nhân, Gia đình, Chuyến đi Đà Lạt) với bộ ví và danh mục riêng hoặc dùng chung.
  - Chế độ chia tiền AA theo đầu người / tỷ lệ phần trăm kèm thuật toán cấn trừ công nợ tối giản số lượt chuyển khoản.

### 4.2. Nhập hàng loạt từ CSV/Excel & Sao lưu đám mây
- **Tham khảo**: Freeman (`bill-import.md`), Realbyte (`ConfigAutoBackupHistory`, `ConfigGoogleDriveBackup`).
- **Phạm vi đề xuất**:
  - Trình **Import CSV/Excel** ánh xạ cột linh hoạt (ngày, nội dung, thu/chi, danh mục) để nhập sao kê ngân hàng hoặc chuyển dữ liệu từ app khác sang.
  - Sao lưu tự động định kỳ nội bộ và tùy chọn đồng bộ **Google Drive** riêng tư của người dùng (mã hóa trước khi tải lên nếu đang bật PIN).
  - Khám phá nhập liệu AI (giọng nói / OCR hóa đơn) ở giai đoạn sau khi hạ tầng offline đã hoàn chỉnh.
