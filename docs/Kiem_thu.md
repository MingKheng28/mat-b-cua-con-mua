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

## Kết quả tám lượt chạy trên bản 1.1.0

| Lượt | Cấu hình | Kết thúc | Ảnh | FPS thấp nhất / trung bình | Lỗi | Cảnh báo |
|---|---|---|---|---|---|---|
| Kết riêng | 1280×720, mặc định | PRIVATE | 17 | 95 / 140,6 | 0 | 0 |
| Trích đoạn | 1280×720, mặc định | EXCERPT | 16 | 108 / 140,8 | 0 | 0 |
| Độ bền | 1280×720, mặc định | dừng theo kịch bản | 13 | 112 / 139,3 | 0 | 1 |
| Chế độ nhẹ | 1280×720, tắt tiếng, chữ 200%, hù nhẹ | PRIVATE | 17 | 93 / 140,5 | 0 | 0 |
| 1080p | 1920×1080, mặc định, không chụp ảnh | PRIVATE | 0 | 138 / 143,6 | 0 | 0 |
| Clip | 854×480, 15 fps cố định | dừng ở CP4 theo thiết kế | 11 | 27 / 46,4 | 0 | 0 |
| Bản đóng gói | 1280×720, mặc định, chạy từ file ZIP đã giải nén | PRIVATE | 16 | 94 / 140,6 | 0 | 0 |
| OpenGL | 1280×720, mặc định, trình dựng hình OpenGL 3.3 | PRIVATE | 16 | 71 / 138,0 | 0 | 0 |

- Lượt "Bản đóng gói" chạy `Mat_B.exe` lấy ra từ `Mat_B_Windows_x64_v1.1.0.zip` sau khi giải nén sang thư mục khác, với hồ sơ chơi thử đã đổi tên trước để bắt đầu từ cài đặt mặc định. Nó chứng minh bản phát hành chạy ngoại tuyến từ chính file EXE trong gói.
- Trong lượt đó bot tự gỡ một lần ở cửa phòng trực tầng trên: nó lùi một nhịp rồi đi tiếp, không bị đẩy lùi lần nào và vẫn đi hết tám chặng tới kết thúc. Đây là bước tự gỡ của bot, không phải bẫy hình học.
- Lượt "OpenGL" chạy cùng bản EXE đó với `--rendering-driver opengl3`, tức trình dựng hình Compatibility trên OpenGL 3.3 thay cho Forward+ trên Vulkan. Game chơi trọn tới kết thúc, không lỗi và không cảnh báo. Hình vẫn đủ vật liệu, biển báo và ánh đèn, nhưng mất lớp sương thể tích và nền sân bớt ướt; đây là mức dự phòng cho máy không có Vulkan, không phải cấu hình khuyến nghị.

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

## Đối chiếu với phản hồi của người chơi

Mỗi ý trong phản hồi gốc được đối chiếu với bằng chứng trên bản Windows 1.1.0 đang chạy.

| Ý của người chơi | Bằng chứng |
|---|---|
| "Không có kinh dị chỗ nào" | Ba tình huống ở bảng trên, ảnh `kinh_di_1`, `kinh_di_2`, `kinh_di_3` trong `v14_private` và `v14_excerpt`, phụ đề giải thích quy tắc ngay trong cảnh. Chế độ nhẹ vẫn giữ manh mối và tiến độ. |
| "Không có bối cảnh" | Ảnh `01_mo_dau` hiện dòng "Bến Dâu, khu tập thể dãy B — Hà Nội, một đêm mưa năm 2012."; `03_san` có biển PHÒNG TRỰC và BẾP CHUNG, dây phơi, mưa, nền ướt. |
| "Không thể hiện được cốt truyện" | Mở đầu nêu An trở về trả cuộn băng của mẹ và lời nhắn của Hảo. Sổ có mục tiêu, gợi ý ba mức và mẩu lưu trữ. Hai kết PRIVATE và EXCERPT đều chơi tới được. |
| "Không rõ nhân vật cần làm gì" | Dòng mục tiêu ở góc trái trên mọi ảnh, ví dụ "Mở sổ điểm danh trong phòng trực tầng trên · J Sổ", kèm khoảng cách tới mục tiêu và vòng dẫn đường. Mở đầu nêu việc đầu tiên và các phím điều khiển. |
| "Đồ họa không đẹp, ảnh tự gen áp lên tường chưa thực tế" | Tường, sàn và mái tôn dùng bộ albedo, normal và roughness lặp theo vật liệu trong `game/art/t`, có nguồn dựng trong `production/textures_raw`. Đèn ấm trong nhà đối với mưa lạnh ngoài sân. Ảnh `truoc` của bản 1.0.0 đặt cạnh `v14_*` để so. |
| "Chưa chỉn chu, chưa hoàn thiện" | Tám lỗi đã sửa ở trên, 0 lỗi trong cả tám lượt chạy và chỉ một cảnh báo của trình nạp Vulkan, lõi 78 đạt 0 hỏng, lượt chạy từ chính gói ZIP phát hành và lượt chạy trên OpenGL. |

## Tương thích bản lưu của 1.0.0

Bản 1.1.0 đọc được bản lưu do 1.0.0 ghi. Căn cứ:

- `game/Slots.gd` và `game/Story.gd` không thay đổi kể từ commit gốc `4ed8fb0`, nên định dạng tệp và bộ giải mã điểm lưu giống hệt 1.0.0.
- `save_progress()` trong `game/Main.gd` giống hệt 1.0.0.
- `load_progress()` chỉ thêm bốn dòng đồng bộ trạng thái mới sau khi nạp (`horror.sync`, `rule_taught`, `rule_pending`, `last_cp`), tất cả suy ra từ `story.cp` đã đọc; đường đọc `Slots.latest` và `Story.from_checkpoint` không đổi.

Chưa có lượt chạy nào nạp thật một tệp bản lưu do bản 1.0.0 ghi, vì các lượt tự chơi đều ghi đè ô lưu. Đây là căn cứ từ mã nguồn, không phải từ một lượt chạy chéo phiên bản.

## Giới hạn

- Bot biết trước đường đi và lời giải nên lượt chạy chỉ dài khoảng hai phút. Mục tiêu 30–45 phút là ước tính cho người chơi lần đầu; chưa có đo thời lượng với người chơi thật.
- Tình huống mất tiêu điểm được mô phỏng bằng thông báo tiêu điểm của cửa sổ, không phải alt-tab thật.
- Mọi phép đo trên một máy duy nhất (RTX 3060). Đã chạy cả Vulkan lẫn OpenGL 3.3, nhưng chưa thử trên card đồ hoạ khác hay trên máy không có GPU rời.
- Lượt độ bền dừng ở cp=3 nên không phủ tới đoạn cuối; đoạn cuối do hai lượt kết riêng và trích đoạn phủ.

## SHA-256 của bản đã chạy

Mat_B.exe  b493c1d53fb915f7805f360cfe42d1c3126e720dfc234a4b0f2feb99200f9a4b

Mat_B.pck  22d0f123fbfa50ffc675c6495830867368033f6f96d821ff27c82a7ee490eacd

Mat_B_Windows_x64_v1.1.0.zip  bcebed18216ce495beb479e6e1daf58299e5de03fae6aa275a3c3b8b34811abb

File EXE trùng mã băm với bản 1.0.0 vì nó là nguyên mẫu xuất chính thức của Godot 4.4.1; toàn bộ nội dung game nằm trong file PCK. Bảng đầy đủ nằm ở `docs/SHA256SUMS.txt`.
