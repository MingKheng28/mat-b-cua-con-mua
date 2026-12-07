# Kiểm thử bản Windows 1.0.0

Ngày 08/12/2026. Godot 4.4.1, renderer OpenGL Compatibility, NVIDIA GeForce RTX 3060, cửa sổ 1280×720. Lượt tự điều khiển dùng input di chuyển, tia va chạm thực và nút giao diện. Ảnh được đọc từ framebuffer của game.

- Bản EXE xuất cho Windows đi đủ CP1–CP7. Đã đi lên và xuống hai vế cầu thang, thử đáp án sai, ghi đủ ba mẫu, hỏi Hảo, chép băng và đi bộ về sân để xem cả hai kết.
- Tải lại CP7, kiểm kết riêng và trích Q01. Thử sổ, mẩu lưu trữ, lựa chọn sai/đúng, đổi phím J, chữ 200%, chế độ nhẹ và tắt tiếng.
- Bản EXE đạt 154/154 điều kiện của lượt chạy. Kiểm tra lõi riêng đạt 35/35, gồm trường hợp bản lưu hỏng và quay về bản hợp lệ. Nhật ký của hai lượt này không có dòng lỗi.
- Sáu ảnh thật nằm trong screenshots. Một lỗi kẹt ở mép sàn cuối thang đã được sửa và kiểm tra lại hai chiều. Mặt đứng, lá cây, vải, áo mưa và mặt máy cầm tay đã được chỉnh sau khi xem ảnh.
- Mục tiêu 30–45 phút dành cho người chơi lần đầu. Chưa có đo thời lượng độc lập với người chơi mới. Lượt chạy QA biết trước đường và lời giải. Các phép thử ở trên có phạm vi một cấu hình Windows.
- Tệp thử, cache, dữ liệu chơi thử, engine và model TTS dùng khi sản xuất không nằm trong mã nguồn phát hành.

## SHA-256 của bản đã chạy

Mat_B.exe  b493c1d53fb915f7805f360cfe42d1c3126e720dfc234a4b0f2feb99200f9a4b

Mat_B.pck  c861dbec343f98a1447664bcbdba4a7ce8429f84a9d855fbe238ee473c0d3cc0
Đã chạy trực tiếp điểm vào mặc định của EXE ở menu, thoát với mã 0 và không có cảnh báo hay lỗi trong nhật ký cuối. Đã nhập dự án từ bản clone sạch và xuất lại Windows.
