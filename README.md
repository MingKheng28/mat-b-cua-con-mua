# Mặt B của cơn mưa — bản 1.1.0

Trò chơi kinh dị tâm lý góc nhìn thứ nhất bằng tiếng Việt. An trở lại khu tập thể Bến Dâu vào một đêm mưa năm 2012 để phục hồi cuộn băng năm 1998 mà Hảo nhờ cô tìm. Mặt A dừng giữa lúc điểm danh; khoảng trống hai phút giữa 20:07 và 20:09 chỉ có mặt B giải thích được.

Bản 1.1.0 là vòng hoàn thiện sau phản hồi người chơi: có bối cảnh mở đầu, mục tiêu hiện rõ trên màn hình, ba tình huống kinh dị có quy tắc và cách ứng phó, vật liệu tường có normal và roughness thật, và các lỗi điều khiển đã sửa.

## Chạy từ mã nguồn

Dùng Godot 4.4.1 Standard. Import `game/project.godot`, đợi nhập tài sản rồi nhấn F5 (hoặc F6 trên Main.tscn). Dự án dùng renderer Forward+ trên Vulkan. Toàn bộ hình, giọng tiếng Việt, âm vật và mô hình cần để chơi đều nằm trong thư mục `game`.

## Điều khiển

| Phím | Việc |
|---|---|
| W A S D | Đi |
| Chuột | Nhìn quanh |
| E | Dùng vật đang nhìn |
| J | Mở sổ (mục tiêu, gợi ý ba mức, mẩu lưu trữ) |
| Q | Dừng hoặc bật máy ghi |
| Esc | Đóng lớp đang mở, hoặc tạm dừng |

Có thể đổi phím, chỉnh độ nhạy chuột, góc nhìn, cỡ chữ, âm lượng, phụ đề và mức hù (chế độ nhẹ vẫn giữ đủ manh mối và tiến độ).

## Quy tắc của máy ghi

Khi máy đang ghi, nó phát lại tiếng của chỗ An vừa đi qua. Nếu tiếng phát ra ở nơi không có nguồn, bấm Q để dừng máy hoặc lùi về vùng có đèn. Để mặc thì An bị đẩy lùi về chỗ sáng. Ba tình huống: bếp (điềm báo sớm), phòng trực (không gian quen thuộc đã đổi khi quay lại), cầu thang (cao trào trong lối hẹp).

## Xuất Windows

Cài export templates chính thức của Godot 4.4.1, chọn preset Windows Desktop. Từ thư mục `Source` trên PowerShell, sau khi tạo thư mục đích:

~~~powershell
godot --editor --import --path game
godot --headless --path game --export-release "Windows Desktop" "../Windows/Mat_B.exe"
~~~

Giao file EXE và PCK cùng thư mục. Bản Windows chạy ngoại tuyến từ file EXE, không cần cài Godot. Checkpoint luân phiên ở `user://`; bản Windows dùng thư mục `BenDau_MatB` trong `AppData/Roaming`. Có thể quay lại CP7 từ credit để xem kết còn lại.

## Kiểm thử lại

Kiểm thử lõi trạng thái và lưu/khôi phục, không cần màn hình:

~~~powershell
godot --headless --path game --script ../tools/test_logic.gd
~~~

Hai lượt tự chơi bằng phím và chuột thật, đi hết một kết hoặc chạy bộ kiểm thử độ bền (đáp sai, quay lại, hủy, alt-tab, bản lưu hỏng). Chạy trên bản EXE đã xuất, tham số sau `--` là của game:

~~~powershell
./Mat_B.exe --resolution 1280x720 -- --play="<thư mục ảnh>|PRIVATE"
./Mat_B.exe --resolution 1280x720 -- --play="<thư mục ảnh>|EXCERPT"
./Mat_B.exe --resolution 1280x720 -- --play="<thư mục ảnh>|PRIVATE|mild,mute,zoom"
./Mat_B.exe --resolution 1280x720 -- --qa="<thư mục ảnh>"
~~~

Kết quả và ảnh chụp từ framebuffer nằm trong thư mục ảnh; báo cáo tổng hợp ở `docs/Kiem_thu.md`.

## Nội dung dự án

- `game` chứa scene chính, logic lưu và chuyển trạng thái, mô hình, texture, giọng đọc và tám hồi ức.
- `docs` chứa hồ sơ thiết kế, bộ prompt và ghi nhận kiểm thử.
- `production` chứa tranh nguồn, mô hình tiền kỳ, animatic và mã dựng tài sản.
- `screenshots` chứa ảnh chụp từ game đang chạy: `truoc` là bản 1.0.0, `v14_private` và `v14_excerpt` là hai kết của bản 1.1.0, `v14_qa` là lượt độ bền, `v14_mild` là chế độ nhẹ, `v14_1080` là lượt đo khung hình ở 1920×1080, `v14_clip` chứa đoạn gameplay `clip.avi`, `v15_goi` là lượt chạy từ gói ZIP phát hành, `v16_opengl` là lượt chạy trên trình dựng hình OpenGL.
- `tools` chứa kiểm thử lõi và mã dựng texture.
- Xem `THIRD_PARTY.md` để biết nguồn và giấy phép thành phần ngoài.
