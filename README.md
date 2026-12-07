# Mặt B của cơn mưa

Trò chơi kinh dị tâm lý góc nhìn thứ nhất bằng tiếng Việt. An trở lại khu tập thể Bến Dâu để phục hồi một cuộn băng cũ và hỏi người trong băng muốn gửi nó cho ai.

## Chạy từ mã nguồn

Dùng Godot 4.4.1 Standard. Import `game/project.godot`, đợi nhập tài sản rồi nhấn F6 trên Main.tscn hoặc F5. Trên Windows chọn renderer Compatibility. Toàn bộ hình, giọng tiếng Việt, âm vật và mô hình cần để chơi đều nằm trong thư mục game.

## Điều khiển

WASD để đi, chuột để nhìn, E dùng vật, J mở sổ, Esc đóng lớp đang mở hoặc tạm dừng. Có thể đổi phím, chỉnh góc nhìn, chữ, âm lượng và mức hù. Đi tới nguồn sáng trong phòng trực, đối chiếu thẻ và nghe âm vật ở bếp. Tám mẩu lưu trữ ở sân và hiên có lời kể dài và câu hỏi đối chiếu riêng.

## Xuất Windows

Cài export templates chính thức của Godot 4.4.1, chọn preset Windows Desktop. Ví dụ từ thư mục game trên PowerShell, sau khi tạo thư mục đích:

~~~powershell
godot --editor --import --path .
godot --headless --path . --export-release "Windows Desktop" "D:/Builds/Mat_B.exe"
~~~

Giao file EXE và PCK cùng thư mục. Checkpoint luân phiên ở user://; bản Windows dùng thư mục BenDau_MatB trong AppData/Roaming. Có thể quay lại CP7 từ credit để xem kết còn lại.

## Nội dung dự án

- `game` chứa scene chính, logic lưu và chuyển trạng thái, mô hình, texture, giọng đọc và tám hồi ức.
- `docs` chứa hồ sơ thiết kế, prompt và ghi nhận kiểm thử.
- `production` chứa tranh nguồn, mô hình tiền kỳ, animatic và mã dựng tài sản.
- `screenshots` chứa ảnh chụp từ game đang chạy.
- Xem THIRD_PARTY.md để biết nguồn và giấy phép thành phần ngoài.
