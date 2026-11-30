# ScannerQR

Ứng dụng SwiftUI tạo và quét QR, giao diện Dark Glass / Neon, hỗ trợ iOS 16 trở lên. Branding trong ứng dụng: **Made by HMTCoder**.

## Build trên GitHub Actions

Mỗi lần push lên `main`, workflow `.github/workflows/build-ipa.yml` tạo `ScannerQR-unsigned.ipa` và lưu trong artifact `ScannerQR-unsigned-ipa`. Có thể chạy thủ công từ tab Actions → Build unsigned IPA → Run workflow. IPA chưa ký; cần ký/cài bằng công cụ phù hợp với thiết bị.

Workflow cài XcodeGen, sinh project từ `project.yml`, build iOS device với signing tắt, sau đó đóng gói thư mục `Payload/ScannerQR.app` thành IPA.

## Chức năng

- Quét QR bằng camera hoặc chọn ảnh để nhận diện bằng Vision.
- Tạo QR từ văn bản, đường dẫn, Wi-Fi, vCard; chỉnh màu, nền, bo góc và logo.
- Tạo QR Art từ ảnh đã nén thành data URL và chia sẻ/lưu ảnh QR.
- Lịch sử quét/tạo được lưu cục bộ trên thiết bị.
- Cài đặt màu neon, tốc độ hiệu ứng và phản hồi haptic.

Ảnh chuyển thành data URL chỉ thích hợp với ảnh nhỏ; dữ liệu lớn vượt khả năng chứa của QR. App không tự tải ảnh lên dịch vụ bên ngoài.
