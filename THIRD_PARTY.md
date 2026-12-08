# Ghi công

Game dùng Godot Engine 4.4.1. Godot Engine, Copyright (c) 2014-present Godot Engine contributors và 2007-2014 Juan Linietsky, Ariel Manzur, MIT. Bản phân phối có kèm GODOT_LICENSE.txt và GODOT_COPYRIGHT.txt. [Trang giấy phép Godot](https://godotengine.org/license/).

Giọng đọc tiếng Việt được tạo offline bằng Piper từ mô hình vi_VN-vais1000-medium do cộng đồng Piper phát hành. Dữ liệu VAIS-1000 Vietnamese Speech Synthesis Corpus, CC BY 4.0 theo model card. Giọng đọc đã được tạo từ lời thoại hư cấu mới, lọc dải tần theo thiết bị và mã hóa OGG. Piper và trọng số mô hình là công cụ sản xuất, không cần cài để chạy game. [Model card](https://huggingface.co/rhasspy/piper-voices/blob/main/vi/vi_VN/vais1000/medium/MODEL_CARD) · [Kho dữ liệu VAIS](https://ieee-dataport.org/documents/vais-1000-vietnamese-speech-synthesis-corpus) · [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

Tranh concept, mặt đứng và ảnh cành lá được sinh bằng ImageGen cho dự án. Lưới 3D, không gian, hiệu ứng, âm vật, nhạc ba nốt và kịch bản được dựng cho Bến Dâu. Font giao diện được yêu cầu qua font hệ thống của máy. Hồ sơ thiết kế dẫn nguồn các tác phẩm đối chiếu và tư liệu đời sống.

Sáu bộ vật liệu bề mặt trong `game/art/t` (gạch, bê tông, vữa, cửa chớp, gạch terrazzo, mái tôn) được dựng cho dự án: ảnh gốc do ImageGen sinh nằm ở `production/textures_raw`, còn bản đồ albedo, normal và roughness lặp liền mạch được tính bằng `tools/make_textures.mjs` (Node, thư viện sharp). Không dùng ảnh chụp hay texture tải về từ nguồn ngoài.

Âm mưa dùng chung một tệp `rain.ogg` cho nền và cho hai nguồn phát định vị trên mái tôn; tệp này do dự án tổng hợp, không lấy từ thư viện âm thanh nào.
