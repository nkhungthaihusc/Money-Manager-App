# Phân tích REA 3 ứng dụng quản lý chi tiêu và đối chiếu với `Money-Manager-App`

> **Lưu ý phương pháp**: Toàn bộ nhận định về 3 ứng dụng mục tiêu dựa trên **phân tích tĩnh bằng REA (`rea@7.0.0`, JADX headless MCP `0.8.0`)** từ file `base.apk` lấy từ thiết bị Android qua ADB. Phân tích tĩnh không thực thi ứng dụng nên không quan sát hành vi runtime thực tế, API backend hay tính năng phía server. Với `com.freeman.moneymanager` (Flutter AOT), phần logic Dart nằm trong `libapp.so` (không giải mã Dart source), nên phân tích kết hợp lớp Android wrapper (JADX) và danh mục asset/hướng dẫn đóng gói trong `assets/flutter_assets`.

---

## 1. Phạm vi & Bằng chứng REA (Evidence Ledger)

| Ứng dụng | Package / Phiên bản | Tech stack (quan sát) | Artifact SHA-256 (`base.apk`) | REA Evidence IDs chính |
| --- | --- | --- | --- | --- |
| **Wallet** (BudgetBakers) | `com.droid4you.application.wallet` (`9.4.1`, code `90198`) | Native Android (16,717 classes, 230 components) | `48207230...90f4788` | `ev_20316624...0682c1a` (`inspect_artifact`), `ev_17a1ccb4...c1015c` (`inspect_android_package`), `ev_37d3d787...ef6101` (`wallet.modules`), `ev_0f06edfa...0ba897` (`wallet.activity`), `ev_874ce4f1...c8bf8` (`MagicRuleFormActivity`) |
| **Money Manager** (Realbyte) | `com.realbyteapps.moneymanagerfree` (`4.13.3 GF`, code `1214`) | Native Android + Highcharts WebView charts (43,596 classes, 249 components) | `97ca8dd2...3b916a5` | `ev_b5d8955f...ae25ac` (`inspect_artifact`), `ev_aa6023e8...06ca3e` (`inspect_android_package`), `ev_705cbd40...36ef6` (`com.realbyte.money`), `ev_e50ce80e...1f8dcf` (`Installment`), `ev_2273cfd2...fb074` (`ConfigSetCarryOver`) |
| **Money Manager** (Freeman) | `com.freeman.moneymanager` (`1.1.153`, code `381`) | **Flutter** + Android wrapper Glance/Notifications (13 Java/Kotlin classes, 65 components) | `2aef19c4...0caf6c` | `ev_19bf039b...6b000` (`inspect_artifact`), `ev_5a4afa5f...5e93a` (`inspect_android_package`), `ev_dfeb30dc...9e038` (`com.freeman`), `ev_ec7b0364...a045f` (`MoneyNotificationListenerService`) |

---

## 2. Phân tích điểm mạnh từng app (dựa trên bằng chứng REA)

### 2.1. `com.droid4you.application.wallet` (Wallet by BudgetBakers)

Mạnh nhất về **mô hình tài chính cá nhân toàn diện và tự động hóa quy tắc**:

1. **Đa tài khoản & phân loại tài sản sâu** (`modules.accounts`, `AccountSubTypeSelectionActivity`, `InvestmentAccountDetailActivity`, `modules.investments`):
   - Tách riêng tài khoản tiền mặt, ngân hàng, đầu tư/chứng khoán/crypto (`AssetsListActivity`, `CryptoPickerActivity`, `AddSharesActivity`), hỗ trợ đa tiền tệ (`CurrencyListActivity`).
2. **Quy tắc tự động ("Magic Rules")** (`modules.magic_rules.MagicRuleFormActivity`, `ev_874ce4f1...c8bf8`):
   - Cho phép định nghĩa rule tự gán `category`, `labelIds`, `note`, `payee`, `contact`, `recordType` dựa trên `fromAccountId` / dữ liệu giao dịch.
3. **Tách giao dịch & Nhãn đa chiều**:
   - `SplitTransactionActivity`: 1 hóa đơn siêu thị có thể tách thành nhiều danh mục (Ăn uống + Gia dụng).
   - `modules.labels.LabelPickerActivity`: Gắn nhiều tag độc lập với cây danh mục (ví dụ `#du-lich-da-lat`, `#hoan-tien`).
4. **Mục tiêu tiết kiệm & Sổ công nợ**:
   - `modules.goals` (`GoalCreateActivity`, `GoalDistributeSavingsActivity`, `GoalRemoveSavingsActivity`): theo dõi quỹ tiết kiệm có phân bổ/rút vốn.
   - `modules.debts` (`DebtActivity`, `DebtCreateBorrowChooseActivity`, `DebtBasedOnRecordActivity`): quản lý vay/cho vay gắn `modules.contacts` và giao dịch phát sinh.
5. **Thanh toán định kỳ & Danh sách mua sắm**:
   - `modules.planned_payments` (`PlannedPaymentDetailActivity`, `StandingOrdersActivity`) cho hóa đơn lặp lại.
   - `modules.shoppinglist` cho checklist đi chợ/mua sắm gắn chi tiêu.
6. **Ghi nhanh & Tiện ích thực tế**:
   - Đính kèm ảnh hóa đơn (`ReceiptViewActivity`), quét mã vạch (`BarCodeActivity`), chọn vị trí (`PlacePickerActivity`), thẻ tích điểm (`LoyaltyCardActivity`).
   - Tự động bắt thông báo thanh toán / SMS (`PayAndTrackNotificationListenerService`, `SmsBankSelectionActivity`), nhập sao kê (`component.imports`), Home Widget (`QuickAddWidget`, `OneClickWidget`), khóa sinh trắc học (`BiometricAuthActivity`).

---

### 2.2. `com.realbyteapps.moneymanagerfree` (Money Manager by Realbyte)

Mạnh nhất về **tốc độ nhập liệu, kế toán tài sản/thẻ tín dụng và phân tích theo chu kỳ**:

1. **Hệ thống tài khoản, Chuyển khoản & Thẻ tín dụng thực thụ** (`ui.account.Assets`, `ConfigAssetGroupList`, `ConfigTransferExpense`, `ConfigCardUsageActivity`, `ConfigSetCardTiming`):
   - Mỗi ví/thẻ là một thực thể có số dư riêng, có giao dịch **Chuyển khoản** giữa 2 tài khoản (không làm sai lệch tổng thu/chi), và tính riêng ngày chốt sao kê/thanh toán thẻ tín dụng.
2. **Chu kỳ tháng tài chính & Kết chuyển số dư** (`ConfigMonthStartDayEdit`, `ConfigSetCarryOver` `ev_2273cfd2...fb074`):
   - Cho phép chọn ngày bắt đầu tháng (ví dụ ngày 5 hoặc 10 nhận lương) và bật/tắt **Carry-over** (cộng dồn số dư tháng trước sang tháng sau).
3. **Trả góp, Lặp lại & Mẫu giao dịch ("Bookmark")** (`ui.inputUi.Installment` `ev_e50ce80e...1f8dcf`, `ConfigRepeatList`, `ui.bookmark.Bookmark`, `InputSaveContinue`):
   - Tự động chia khoản chi lớn thành các kỳ trả góp hàng tháng; lưu mẫu giao dịch hay dùng; nút **"Lưu & Tiếp tục"** để nhập nhiều khoản liên tiếp không thoát màn hình.
4. **Danh mục 2 cấp & Máy tính tích hợp**:
   - `ConfigMainCategoryList` / `ConfigSubCategoryList`: danh mục cha–con giúp báo cáo vừa gọn vừa chi tiết.
   - `ui.inputUi.calc.Calc`: hỗ trợ phép tính `+ − × ÷` trực tiếp khi nhập số tiền (ví dụ `45000+15000`).
5. **Lịch xem thu chi theo ngày & Biểu đồ xu hướng đa dạng**:
   - `MainCalendarDayDialog`: lưới lịch tháng hiển thị tổng thu/chi từng ngày, chạm ngày xem ngay chi tiết.
   - `assets/chart/*`: hỗ trợ biểu đồ cột, đường xu hướng nhiều tháng (`line.html`), biểu đồ danh mục con (`pie_sub.html`), mạng nhện (`spiderweb.html`), ngân sách theo thanh (`budgetLineBar.html`).
6. **Tìm kiếm nâng cao, Ghi chú, Backup & Widget**:
   - `PopupDialogSearchFilter`, `ConfigTag`, `MemoListActivity`, sao lưu tự động/Google Drive (`ConfigAutoBackupHistory`, `ConfigGoogleDriveBackup`), đọc SMS/thông báo qua rule (`ConfigSms`, `assets/smsTestMacroDB.mmbak`), 8 mẫu Widget màn hình chính (`2x1`, `2x2`, `4x1`, `4x2`), phím tắt nhập bằng giọng nói (`VoiceInputShortcutActivity`), ẩn/khóa app (`ConfigDevicePassword`).

---

### 2.3. `com.freeman.moneymanager` (Money Manager by Freeman — cùng nền tảng Flutter)

Đáng tham khảo nhất về **UX Flutter hiện đại, chia sẻ/AA và các tính năng tăng giữ chân người dùng**:

1. **Quản lý đa sổ & Sổ chia tiền AA** (`assets/help/articles/cashbook.md`, `aa-cashbook.md`):
   - Tạo nhiều sổ độc lập (Cá nhân, Gia đình, Du lịch, Kinh doanh).
   - Chế độ **Sổ AA**: chia đều, chia theo phần hoặc phần trăm cho nhóm đi ăn/du lịch và tính toán quyết toán tối giản (`aa_smart_settlement`).
2. **Quản lý tài khoản & Công nợ trực quan** (`account-manage.md`, `debt-record.md`, `assets/icon/account/*`):
   - Có các loại tài khoản riêng cho *"Tôi nợ"* (`account_type_i_owe`) và *"Nợ tôi"* (`account_type_owe_me`), kèm tùy chọn loại trừ một tài khoản khỏi tổng tài sản (`not_include_in_total_balance`).
3. **Trải nghiệm nhập liệu & Phản hồi sinh động**:
   - Máy tính tích hợp (`builtin_calculator`) + **Âm thanh phản hồi** (`assets/audio/key.mp3`, `coin.mp3`, `complete_done.mp3`) khi bấm số/lưu.
   - Nhập liệu bằng AI (giọng nói, chụp hóa đơn `ai-record.md`, chat AI `ai-assistant.md`) và nhập hàng loạt từ CSV/Excel/PDF/JSON (`bill-import.md`).
   - Tự động bắt thông báo giao dịch (`MoneyNotificationListenerService` `ev_ec7b0364...a045f`, `SmsBookkeepingReceiver`) đưa vào danh sách **chờ người dùng xác nhận** trước khi ghi vào sổ (`notification_bookkeeping_pending_tasks`).
4. **Lịch xem, Nhắc nhở, Thanh thông báo, Widget & Đa tiền tệ**:
   - Xem lịch theo ngày có tùy chọn ngày bắt đầu tuần (`calendar.md`).
   - Lên lịch định kỳ (`schedule.md`), nhắc nhở ghi chép hàng ngày + nút lối tắt ghim trên thanh thông báo (`reminder.md`, `NotificationActionReceiver`).
   - Đa tiền tệ với bảng tỷ giá khởi tạo (`default_currency_list.json`, `init_currency_rate_list.json`).
   - Tùy chọn **ẩn tổng số dư ngoài trang chủ** (`homepage_hide_total_amount`) để bảo mật khi mở nơi đông người; khóa PIN/sinh trắc học (`USE_BIOMETRIC`).
   - Home Widget Android dùng **Jetpack Glance** (`BalanceWidget`, `DetailsStatisticsWidget`, `IncomeExpenditureAddWidget`), xuất file dữ liệu (`export.md`), đổi theme/cỡ chữ (`theme.md`), và gamification trồng cây tích xu khi ghi chép (`lucky-garden.md`).

---

## 3. Bảng đối chiếu trạng thái triển khai trong `Money-Manager-App`

| Hạng mục từ nghiên cứu REA | Trạng thái hiện tại | Ghi chú kỹ thuật |
| --- | --- | --- |
| Đa ví/tài khoản, chuyển khoản nội bộ, công nợ, định kỳ | **Đã có** | `Wallet`, `WalletTransfer`, `DebtRecord`, `RecurringItem` |
| Biểu đồ xu hướng 6 tháng & xuất CSV | **Đã có** | `MonthlyTrendChart`, `CsvExporter` |
| Lịch tháng, ngày đầu tuần, ẩn số dư, theme/cỡ chữ, Vườn cây | **Đã có (Phase 1)** | `MonthCalendarView`, `AppPreferences`, `LuckyGardenState` |
| Đa tiền tệ, tỷ giá tùy chỉnh, chuyển đổi không lệch | **Đã có (Phase 2)** | `CurrencyRegistry`, snapshot gốc trên `Wallet` / `TransactionItem` |
| Khóa PIN/sinh trắc học, nhắc nhở, thanh thông báo ghim | **Đã có (Phase 3)** | `AppLockService`, `NotificationService`, `NotificationActionReceiver` |
| Home Widget Android (Jetpack Glance) | **Đã có (Phase 4)** | `BalanceWidget`, `DetailsStatisticsWidget`, `IncomeExpenditureAddWidget` |
| Tự bắt thông báo/SMS, máy tính nhập liệu, chu kỳ tháng/carry-over, đa sổ/AA, AI/OCR, Google Drive | **Chưa triển khai** | Xem lộ trình chi tiết trong [future-upgrade-roadmap.md](./future-upgrade-roadmap.md) |
