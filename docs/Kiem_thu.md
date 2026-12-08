# Kiểm thử bản Windows 1.1.0

Ngày 08/12/2026. Godot 4.4.1.stable.official.49a5bc7b6, renderer Forward+ trên Vulkan 1.4.357, NVIDIA GeForce RTX 3060, Windows 11 x64.

## Phương pháp

- Chạy chính file `Mat_B.exe` đã xuất, điểm vào mặc định, không dùng cờ nội bộ nào để điều khiển trạng thái.
- Lượt chơi do bot phát `InputEventKey` và `InputEventMouseMotion` qua `Input.parse_input_event`, tức đúng đường input của người chơi. Bot đi bộ, nhìn, bấm nút giao diện, mở sổ, chọn đáp án. Không teleport, không set cờ.
- Ảnh được đọc từ framebuffer của game đang chạy (`get_viewport().get_texture().get_image()`), không dựng lại ngoài game.
- Mỗi lượt ghi nhật ký đầy đủ; mọi dòng `ERROR` và `WARNING` trong nhật ký đều được đếm.
- Kiểm thử lõi chạy tách riêng: `godot --headless --path game --script ../tools/test_logic.gd`.

## Ba tình huống kinh dị

Mối đe dọa luôn gắn với máy ghi và sự im lặng: máy đang ghi thì phát lại tiếng của chỗ vừa đi qua; nếu tiếng phát ra ở nơi không có nguồn, người chơi phải dừng máy hoặc lùi về vùng đèn.

| Tình huống | Kích hoạt | Dấu hiệu | Phản ứng của người chơi | Hậu quả | Hồi phục |
|---|---|---|---|---|---|
| Bếp chung (điềm báo sớm) | Đã có máy ghi, đang ở sân phía nam bếp, cách bóng 4–9 m | Máy phát lại tiếng gáo trong bếp, bóng đứng giữa bếp dưới đèn, phụ đề giải thích, sổ hiện quy tắc | Chưa cần phản ứng; đây là lúc dạy quy tắc | Không bắt | Bóng tan sau 5,5 s, chờ 12 s trước tình huống kế |
| Cầu thang (cao trào trong lối hẹp) | Đã đủ ba mẫu âm, đang leo vế thứ nhất | Tiếng bước vọng lên từ dưới chân, đèn chiếu nghỉ tụt xuống, bóng đứng trên chiếu nghỉ và tiến lại 0,95 m/s trong bán kính 6 m | Bấm Q dừng máy, hoặc đứng trong vùng đèn 2,2 s | Bị đẩy lùi về chỗ sáng gần nhất, không mất tiến độ | Đèn chiếu nghỉ sáng lại, chờ 14 s; máy tự quay lại sau 22 s nếu đã dừng |
| Phòng trực (không gian quen thuộc đã đổi khi quay lại) | Đã có cuộn B, lên tầng trên và tới gần bàn trực | Đèn phòng đổi sang màu lạnh và tối đi, tiếng chốt cửa phát ra từ phía hiên, bóng đứng sát tường và tiến lại 0,85 m/s trong bán kính 7,5 m | Bấm Q dừng máy, hoặc lùi về vùng đèn | Bị đẩy lùi về chỗ sáng gần nhất | Đèn trở lại, chờ 14 s |

Chế độ "Hù nhẹ" giữ nguyên âm thanh, phụ đề, manh mối và tiến độ; chỉ bỏ bóng người và cho hiện diện tự rút sau 4 s.

## Lỗi đã sửa trong vòng hoàn thiện này

- Mưa rơi xuyên mái tôn trong bếp chung.
- Sợi mưa sát mắt bị phóng đại thành vệt dày.
- Bóng đèn bị cháy trắng thành đĩa.
- Chữ "BẾP CHUNG" bị cánh cửa che.
- Vùng tối đen kịt không đọc được mép bậc cầu thang.
- Phụ đề che mất chiếc máy ghi đang cầm.
- Vòng dẫn đường tại mục tiêu hiện thành vệt trắng lớn ngay trong cảnh kinh dị ở phòng trực. Đã xác định bằng tia dò từ ảnh chụp, sau đó làm mảnh, dịu, ẩn khi lại gần và ẩn hẳn lúc hiện diện xuất hiện.
- Cảnh báo rò rỉ ObjectDB khi thoát game giữa đoạn mở đầu.

## Kết quả sáu lượt chạy trên bản 1.1.0

| Lượt | Cấu hình | Kết thúc | Ảnh | FPS thấp nhất / trung bình | Lỗi | Cảnh báo |
|---|---|---|---|---|---|---|
| Kết riêng | 1280×720, mặc định | PRIVATE | 17 | 95 / 140,6 | 0 | 0 |
| Trích đoạn | 1280×720, mặc định | EXCERPT | 16 | 108 / 140,8 | 0 | 0 |
| Độ bền | 1280×720, mặc định | dừng theo kịch bản | 13 | 112 / 139,3 | 0 | 1 |
| Chế độ nhẹ | 1280×720, tắt tiếng, chữ 200%, hù nhẹ | PRIVATE | 17 | 93 / 140,5 | 0 | 0 |
| 1080p | 1920×1080, mặc định, không chụp ảnh | PRIVATE | 0 | 138 / 143,6 | 0 | 0 |
| Clip | 854×480, 15 fps cố định | dừng ở CP4 theo thiết kế | 11 | 27 / 46,4 | 0 | 0 |

- Cảnh báo duy nhất là của trình nạp Vulkan (`windows_read_data_files_in_registry`), chỉ hiện khi bật `--verbose` và không liên quan tới game. Cảnh báo rò rỉ ObjectDB của vòng trước không còn xuất hiện.
- Lượt 1080p và lượt clip được chạy lại sau khi đổi tên hồ sơ chơi thử thành `BenDau_MatB.v14_cu`, để chúng bắt đầu từ cài đặt mặc định chứ không kế thừa chế độ nhẹ của lượt trước.
- FPS của lượt clip thấp vì trình ghi phim cố định 15 khung hình mỗi giây; không phản ánh tốc độ chơi thật. Đoạn phim dài 1 phút 14 giây (1124 khung hình).
- Mốc chặng của lượt kết riêng (giây, cp): 4,6 → 7,2 → 25,9 → 54,7 → 70,5 → 80,7 → 87,3 → 96,2; cả lượt 114 giây.
- Lõi trạng thái và lưu/khôi phục: 78 đạt, 0 hỏng.

## Những gì lượt độ bền đã chứng minh

- Đáp sai ba lần vẫn ở nguyên màn câu đố (cp=1); sửa lại đúng thứ tự thì lên cp=2.
- Ba mức gợi ý vẫn mở được sau khi sai.
- Đi ngược từ bếp về sân không làm hỏng trạng thái (cp=2).
- Nghe lại rồi hủy không cộng tiến độ (cp=2).
- Mất tiêu điểm thì chuột nhả (0), lấy lại tiêu điểm thì chuột khoá lại (2), bấm chuột khi chuột đang lỏng cũng khoá lại (2).
- Tạm dừng, về màn hình chính rồi tiếp tục: quay lại đúng cp=3 và đúng vị trí.
- Làm hỏng ô lưu mới nhất: màn hình chính vẫn có "Tiếp tục · Điểm lưu 2" và quay về ô còn lại.
- Làm hỏng cả hai ô: màn hình chính không có nút Tiếp tục, và vẫn chơi mới được (cp=0).

## Giới hạn

- Bot biết trước đường đi và lời giải nên lượt chạy chỉ dài khoảng hai phút. Mục tiêu 30–45 phút là ước tính cho người chơi lần đầu; chưa có đo thời lượng với người chơi thật.
- Tình huống mất tiêu điểm được mô phỏng bằng thông báo tiêu điểm của cửa sổ, không phải alt-tab thật.
- Mọi phép đo trên một cấu hình Windows duy nhất (RTX 3060, Vulkan 1.4.357).
- Lượt độ bền dừng ở cp=3 nên không phủ tới đoạn cuối; đoạn cuối do hai lượt kết riêng và trích đoạn phủ.

## SHA-256 của bản đã chạy

Mat_B.exe  b493c1d53fb915f7805f360cfe42d1c3126e720dfc234a4b0f2feb99200f9a4b

Mat_B.pck  22d0f123fbfa50ffc675c6495830867368033f6f96d821ff27c82a7ee490eacd

File EXE trùng mã băm với bản 1.0.0 vì nó là nguyên mẫu xuất chính thức của Godot 4.4.1; toàn bộ nội dung game nằm trong file PCK.
