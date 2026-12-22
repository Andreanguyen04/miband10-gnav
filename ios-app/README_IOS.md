# Hướng dẫn tạo file `.ipa` và cài lên iPhone bằng Sideloadly

> Vì máy tính hiện tại chạy **Windows** (không có macOS / Xcode), bạn không thể biên dịch trực tiếp file `.ipa` tại chỗ.
> Dự án đã được cấu hình sẵn **XcodeGen + GitHub Actions macOS** để build file **`GNavBand-unsigned.ipa`** miễn phí trên đám mây trong ~3 phút!

## Bước 1: Đưa dự án lên GitHub (miễn phí)
1. Tạo 1 repository mới trên https://github.com (ví dụ: `miband10-gnav`).
2. Upload toàn bộ thư mục `miband10-gnav/` (bao gồm cả thư mục ẩn **`.github/workflows/build-ios-ipa.yml`** và **`ios-app/`**) lên nhánh `main`.
   *(Có thể kéo thả bằng GitHub Desktop hoặc đẩy bằng `git push`.)*

## Bước 2: Tải file `GNavBand-unsigned.ipa`
1. Mở repository trên GitHub → chọn tab **Actions**.
2. Chọn workflow **Build iOS IPA (Unsigned for Sideloadly)** → nếu chưa tự chạy thì bấm **Run workflow**.
3. Chờ khoảng 2–4 phút cho hiện dấu tích xanh ✅.
4. Kéo xuống mục **Artifacts** → tải **`GNavBand-unsigned-ipa`** về máy rồi giải nén để lấy **`GNavBand-unsigned.ipa`**.

## Bước 3: Cài lên iPhone bằng Sideloadly (từ Windows)
1. Tải **Sideloadly** tại https://sideloadly.io *(nhớ cài iTunes & iCloud bản trực tiếp từ Apple, không dùng bản Microsoft Store)*.
2. Cắm iPhone vào máy tính bằng cáp USB và bấm **Tin cậy máy tính này**.
3. Trên iPhone: vào **Cài đặt → Quyền riêng tư & Bảo mật → Chế độ nhà phát triển (Developer Mode)** → bật lên và khởi động lại.
4. Kéo **`GNavBand-unsigned.ipa`** vào cửa sổ Sideloadly → nhập **Apple ID miễn phí** → bấm **Start**.
5. Khi xong, vào **Cài đặt → Cài đặt chung → Quản lý VPN & Thiết bị** → chạm Apple ID của bạn → bấm **Tin cậy (Trust)**.
   *(Với Apple ID miễn phí, cần gia hạn lại mỗi 7 ngày qua Wi-Fi/USB.)*

## Bước 4: Bật chỉ đường lên Mi Band 10
1. Mở **GNav Band** trên iPhone → cho phép quyền **Vị trí (Always)** và **Thông báo**.
2. Mở **Mi Fitness** → **Thiết bị** → **Thông báo ứng dụng** → bật cho **GNav Band**.
3. Quay lại **GNav Band** → bấm **Thử Mi Band 10** hoặc **Chạy Demo** để kiểm tra rung & hiển thị ngay trên Mi Band 10!
4. Sau đó nhập điểm đến bất kỳ (VD: `Chợ Bến Thành`) → chọn kết quả → đi thẳng theo hướng dẫn (app tự đẩy thông báo mũi tên, khoảng cách, ETA sang Mi Band 10).
