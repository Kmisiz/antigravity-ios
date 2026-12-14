# Antigravity iOS

App iOS bọc trực tiếp `https://antigravity.google.com/` theo kiểu native full-screen (không thanh địa chỉ Safari, có splash screen tối, giữ phiên đăng nhập Google, chặn zoom khi gõ phím).

## Cách 1: Build app native `.ipa` (khuyên dùng — giống app thật 100%, giữ session Google tốt)

Vì đang ở Windows không có Xcode, repo đã cấu hình sẵn **XcodeGen** + **GitHub Actions (`macos-15`)** để build ra file `.ipa` tự động:

1. Tạo repo GitHub mới (private hoặc public đều được) và push thư mục `AntigravityIOS` lên nhánh `main`.
2. Vào tab **Actions** trên GitHub → workflow **Build Unsigned IPA** sẽ tự chạy (hoặc bấm **Run workflow**).
3. Chờ build xong, tải artifact **`Antigravity-ipa`** (giải nén lấy `Antigravity.ipa`).
4. Cài `Antigravity.ipa` vào iPhone bằng một trong các công cụ sau:
   - **Sideloadly** (Windows/Mac, cắm cáp USB, điền Apple ID thường).
   - **AltStore / SideStore** (tự gia hạn mỗi 7 ngày qua Wi-Fi).
   - **TrollStore** (nếu máy hỗ trợ, cài vĩnh viễn không hết hạn).

Nếu có máy Mac + Xcode:

```bash
brew install xcodegen
xcodegen generate
open Antigravity.xcodeproj
```

Chọn iPhone thật rồi bấm **Run (Cmd+R)**.

## Cách 2: Cài nhanh không cần build bằng `.mobileconfig`

1. Gửi file `Antigravity.mobileconfig` sang iPhone (AirDrop, Telegram, iCloud Drive, hoặc mở từ Safari).
2. Trên iPhone, chọn **Cho phép** tải hồ sơ cấu hình.
3. Mở **Cài đặt → Đã tải về hồ sơ → Antigravity → Cài đặt**.
4. App **Antigravity** sẽ xuất hiện trên màn hình chính, mở lên chạy toàn màn hình không hiện thanh Safari.

> Lưu ý: Web Clip chạy trên container riêng của iOS nên nếu trang redirect sang `accounts.google.com` để đăng nhập mà bị mở sang Safari, hãy dùng **Cách 1 (`.ipa`)** vì app native đã gắn User-Agent Safari di động và giữ luồng OAuth ngay bên trong app.
