Đây là toàn bộ nội dung file `README.md` hoàn chỉnh cho dự án Mobile. Bạn chỉ cần nhấn vào nút "Copy" ở góc khối code bên dưới và dán vào file là xong:
# Learning_Path Mobile App

Ứng dụng di động thuộc hệ thống "Academic Advisor", hỗ trợ sinh viên HCMUS tư vấn học tập thông qua AI.

## 🏗 Công nghệ & Yêu cầu
- **Framework**: Flutter SDK 3.19+.
- **Công cụ**: Android Studio (cho SDK & Emulator), VS Code (IDE khuyến nghị).
- **Quản lý trạng thái**: Provider.
- **Cấu hình**: flutter_dotenv.

## ⚙️ Hướng dẫn cài đặt

### 1. Chuẩn bị
- Đảm bảo đã cài đặt Flutter SDK và Android Studio.
- Mở Terminal tại thư mục project và cài đặt thư viện:
  ```bash
  flutter pub get

### 2. Cấu hình môi trường (.env)

Tạo file `.env` ở thư mục gốc (ngang hàng với thư mục `lib`) với nội dung:

```ini
API_BASE_URL=http://localhost:8080/api/v1
AGENT_API_URL=http://localhost:8000

```

*Lưu ý: Thay `localhost` bằng IPv4 máy tính của bạn khi chạy trên thiết bị thật.*

---

## 🚀 Hướng dẫn sử dụng

### 1. Chạy ứng dụng (Chế độ Dev)

Yêu cầu: Kết nối thiết bị ảo (Emulator) hoặc điện thoại thật (bật USB Debugging).

**Cách 1: Chạy qua IDE (Khuyến nghị)**

* Mở thư mục bằng VS Code/Android Studio.
* Nhấn nút **Run** (tam giác xanh) để khởi chạy.
* **Hot Reload**: Sửa code và bấm `Ctrl + S`, app tự động cập nhật.

**Cách 2: Chạy qua Terminal**

* Lệnh chạy: `flutter run`
* Khi sửa code, bấm phím **'r'** trong Terminal để Hot Reload thủ công.

### 2. Biên dịch bản Release (Xuất file APK)

Để tạo file cài đặt cho điện thoại:

```bash
flutter build apk --release

```

File APK sẽ xuất ra tại: `build/app/outputs/flutter-apk/app-release.apk`.

### 3. Tính năng chính

* **Xác thực**: Đăng ký, đăng nhập hệ thống.
* **AI Chatbot**:
* Hỗ trợ chế độ Khách (Guest) và User.
* Sidebar quản lý Lịch sử hội thoại (Ghim, Đổi tên, Xóa).
* Gợi ý câu hỏi tiếp theo thông minh.


* **Giao diện**: Hỗ trợ Dark/Light mode.

---
