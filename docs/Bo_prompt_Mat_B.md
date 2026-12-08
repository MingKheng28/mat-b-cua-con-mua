# Mặt B của cơn mưa — Bộ prompt sản xuất

Bản 1.1. A01–A04 là prompt gốc gửi cho ImageGen. Các mục M và V mô tả lại quy trình dựng bằng mã hoặc tạo biến thể. Những mục còn lại dành cho các vòng sản xuất sau; K08–K14 là vòng hoàn thiện sau phản hồi người chơi.

## Chất liệu chung

Đính kèm trang hoặc asset ghi ở mỗi mục. Giữ bối cảnh Hà Nội hư cấu năm 2012, hồi ức năm 1998, vôi vàng, chớp xanh, men viền lam, áo chàm và ánh đèn bàn. Giữ tệp nguồn, ghi phiên bản công cụ và đối chiếu kết quả với điều kiện duyệt.

## Tranh nguồn

### A01 · Sân tập thể (tr. 1)

Tệp đã giao: Concept/hero.png.

~~~text
Use case: stylized-concept. Create one cinematic landscape 3:2 key art for an original Vietnamese first-person psychological horror game set in a fictional Hà Nội collective housing block in 2012 on a rainy night. Camera at a woman's eye height on an exterior communal gallery, looking across a small intimate central courtyard at worn butter-yellow limewash, faded blue-green timber louvered shutters, a shallow communal water basin, wire clotheslines and a single very warm desk lamp through a small upstairs broadcast room. Immediate foreground right: partial corner of a silver 1990s portable cassette recorder and blue fabric sleeve cut at the frame, suggesting someone is listening. Moody steel-blue rain and restrained ochre, analog film color, painterly realistic 3D indie art direction, tactile but clean material shapes, readable spatial composition, psychologically uncanny everyday place. No ghosts, no gore, no text, no logos, no HUD, no graphic framing. Original image, not copying any existing game. Designed for full-width editorial print reproduction, legible midtones.
~~~

### A02 · Bàn trực (tr. 25)

Tệp đã giao: Concept/room.png.

~~~text
Use case: stylized-concept. A single widescreen editorial concept frame for an original first-person Vietnamese indie horror game. Tiny disused residents' broadcast room of a fictional Hanoi collective apartment, rainy night in 2012. On a shallow wooden table: period silver double cassette deck with two physically distinct wells, a single small enamel desk lamp and an open ruled exercise book, fabric-covered headphones, thumbwheel labels too small to read. Rear of room: teal timber louvers, one loose cream raincoat on a bentwood chair, pale yellow peeling limewash. Camera at seated human eye height. Gentle painted-realism 3D game concept style with believable meter scale. Warm light only on tape loading area, overcast cold ambient. Focus clearly on desktop interaction. No people, no skulls, no blood, no lettering or captions, no logos, no graphic border. Landscape composition.
~~~

### A03 · An (tr. 9)

Tệp đã giao: Concept/an.png.

~~~text
Use case: stylized-concept. A single landscape game art department character design sheet on pale warm gray paper, an original northern Vietnamese woman An, 29, audio archivist in Hanoi in 2012. Show exactly the same character in three separate non-overlapping views equal scale: frontal neutral A pose full body, side full body, and close portrait in right third. Faded indigo blue long-sleeved cotton work shirt rolled slightly, straight charcoal trousers, simple dark canvas shoes with off-white rubber sole, black bob tucked behind her right ear, ordinary unglamorous face, patient thoughtful expression. Hands empty at sides, no glasses no jewelry. Grounded painterly realistic game art, clear tailoring, consistent face and outfit, restrained studio lighting, no writing, no titles, no grid, no watermarks.
~~~

### A04 · Gian bếp (tr. 19)

Tệp đã giao: Concept/foley.png.

~~~text
Use case: stylized-concept. Landscape closely observed cinematic game concept still life inside a shared Vietnamese apartment kitchen in Hanoi on a rainy night. Foreground left, an aluminum dipper inverted on a chipped white enamel washbasin with a thin navy rim; centre at arm's reach a cotton string tied to the door latch; far right under a sloping corrugated awning, the rain darkens a sill. This single frame tells the ear three distinct sounds: ring of metal, scrape of a wooden door, patter on the roof. One cracked pale ocher wall and worn celadon shutter. Muted intimate print quality, physically credible worn materials, practical lamp, eyes can see the details; painterly realist 3D indie game concept. No human, no supernatural figure, no text, no lettering, no phones, no logos.
~~~

### M01 · An toàn thân (tr. 9, 54)

~~~text
Dùng A03 làm tham chiếu. Dựng An cao khoảng 1,67 m, áo chàm, tóc ngắn, quần than, giày vải đế ngà. Gốc ở sàn, đơn vị mét, Y lên. Xuất GLB 2.0 và ảnh trước, ba phần tư. Duyệt chiều cao, hai bàn tay năm ngón và giày chạm sàn.
~~~

### M02 · Hai tay nhìn gần (tr. 55)

~~~text
Từ A03 và M01, dựng hai cánh tay gồm tay áo, lòng tay và các đốt ngón. Tách mesh ngón cho thao tác bấm phím. Xuất GLB và bản xem trước; ghi tình trạng rig, UV, skin. Duyệt pose cầm máy ở FOV dọc 55, 68, 85 độ.
~~~

### M03 · Chân và giày (tr. 56)

~~~text
Dựng đôi ống quần tối, hai giày vải và đế ngà theo A03. Tách tên trái/phải, gốc ở giữa hai đế. Xuất GLB theo mét và ảnh cúi từ camera 1,55 m. Kiểm quần phủ một phần dây giày, mặt lưới và độ cao tiếp đất.
~~~

### M04 · Máy băng (tr. 53, 57)

~~~text
Dùng A02 dựng đầu cassette rộng 0,45 m với hai hộc. Hộc trái nghe, phải chép, hai trục qua cửa sổ. Mỗi phím Stop, Play, Rew, Fwd, Copy có node riêng. Xuất GLB và ảnh mặt trước, thử phím đi xuống 2–3 mm.
~~~

### M05 · Bộ keycap (tr. 58)

~~~text
Dựng sáu phím W A S D E J tách riêng, mặt chữ nổi tương phản, thân xanh. Cạnh khoảng 22 mm, trục Y là hướng nhấn. Đặt tên node theo phím, xuất GLB và ảnh xiên. Nhãn UI trong game lấy từ phím hiện hành.
~~~

### M06 · Rig tay và socket (tr. 55, 60)

~~~text
Nhập M02 và M04 theo mét. Tạo skeleton tay, giới hạn khớp và socket cho máy ở tay đỡ. Dựng clip Reach, Contact, Release. Chụp ba pose cùng camera và ghi frame chạm để đồng bộ click. Giữ bản lưới ban đầu.
~~~

### M07 · Kiến trúc (tr. 38, 51)

~~~text
Dựng mô-đun hành lang 2 m, cửa chớp, lan can, hai vế thang và chiếu nghỉ có ghế. Giữ ánh đèn đích nhìn từ sân. Xuất cảnh thử cao mắt 1,55 m. Kiểm qua cửa và quay trên chiếu nghỉ bằng thân người thật trong engine.
~~~

### M08 · Bộ vật liệu (tr. 50, 52)

~~~text
Tạo vôi, gỗ chớp xanh, men viền lam và nền ướt. Bám bảng màu trang 50. Xuất albedo, normal, roughness tileable, tờ so khô/ướt dưới cùng ánh sáng. Độ mòn tập trung đúng vùng có tay chạm hoặc nước chảy.
~~~

### V01 · Animatic 24 giây (tr. 67–69)

~~~text
Nhập A01, A04, A02 vào timeline 1280×720 24 fps. Bốn shot 6 giây: sân, gáo, toàn bàn, cận máy. Pan/zoom chậm. Hai tiếng gáo quanh 6,7 s, tiếng phím sau giây 12, âm máy ở shot cuối. Xuất H.264 yuv420p, AAC mono 48 kHz, 576 frame.
~~~

### V02 · Chuyển động sân (tr. 13, 49)

~~~text
Dùng A01 làm khung đầu. Một shot ngang 6 giây, camera cao ngang mắt, tiến chậm về ô sáng. Giữ số cửa, chiều cột, vị trí bể. So frame đầu, giữa, cuối để tìm biến dạng kiến trúc.
~~~

### V03 · Áo mưa trên ghế (tr. 22–24)

~~~text
Góc máy cố định tại chiếu nghỉ, ghế lún một chân, áo kem trượt xuống làm lộ lưng ghế. Chỉ chuyển động ở vật. Dựng biến thể nhẹ có cùng bì giấy. Ghi frame tác động cho Foley.
~~~

### V04 · Quay trailer gameplay (tr. 68)

~~~text
Quay từ bản chạy: sân, chạm gáo, xếp thẻ và mở máy. Giữ HUD thật ở shot giải đố. Cắt trước lời Hảo. Xuất 16:9 có caption, mã build và nguồn từng shot.
~~~

### A05 · Hai kết cùng góc (tr. 34–36, 61)

~~~text
Chụp cùng camera trong phòng trực ở hai kết. Một ảnh chỉ bì Hảo; ảnh còn lại thêm phiếu Q01 vô danh. So hai PNG và mô tả đúng vật thay đổi.
~~~

### A06 · Bố cục HUD (tr. 59)

~~~text
Dựng wireframe cho đi bộ, xem vật, nhật ký và xác nhận cuối. Dùng chữ 100% và 200%. Nhãn E Nhấc gáo dưới tâm. So hai ảnh khi focus bằng phím và khi hover. Kiểm dấu tiếng Việt.
~~~

### S01 · Hai lớp mưa (tr. 62, 64)

~~~text
Tạo mưa ngoài sân và mưa sát mái tôn. Loop 16 giây mỗi lớp. Mưa gần dày hạt hơn. Xuất WAV gốc, OGG, cue caption tiếng Việt. Kiểm mono và vùng chuyển tiếp giữa hai nguồn.
~~~

### S02 · Tiếng gáo (tr. 19–21, 64)

~~~text
Tạo hai va nhôm trên men cách nhau chừng một phần tư giây. Cao độ và đuôi khác nhau. Xuất ba take, tệp gốc, caption Hai tiếng nhôm chạm vành men. Nghe bằng loa bàn nhỏ.
~~~

### S03 · Mô-típ nhạc (tr. 63, 66)

~~~text
Soạn Rê–Fa–Mi thưa, dùng khoảng trống giữa hai tiếng gáo làm nhịp. Xuất stem thấp, ngân cao và mưa riêng. Chừa chỗ cho lời xin phép của Hảo. Kiểm âm khi tắt riêng nhạc.
~~~

### S04 · Phím và ghế (tr. 24, 62)

~~~text
Tạo tiếng Stop, mô-tơ và ghế lún. Biến thể ghế nhẹ dùng tiếng vải dài hơn. Xuất cue riêng, ghi onset và so mức đỉnh khi chồng thoại.
~~~

### N01 · Đối chiếu niên biểu (tr. 8–12, 25–27)

~~~text
Lập bảng người nói, thiết bị thu, giờ sự việc và giờ sao. Tìm câu khiến lời nhắc lại năm 1998 có thể bị hiểu là thu đồng thời. Sửa nhỏ nhất và giữ quyền quyết định của Hảo năm 2012.
~~~

### N02 · Đạo diễn giọng (tr. 28–30, 65)

~~~text
Biên soạn cue sheet từ nguyên văn C06. Giữ cậu–tớ, giới hạn Q01 và khoảng ngừng trước khi Hảo trả lời. Xuất ID, câu thoại, người nói, sắc thái, khoảng ngừng và đường dẫn take.
~~~

### N03 · Hai kết (tr. 34–36, 47)

~~~text
Viết thử hai phản hồi sau bàn giao. Cả hai đều gửi bản đủ cho Hảo. Chỉ EXCERPT giữ Q01 vô danh. Mỗi kết có một vật khác biệt và một câu cuối. Đối chiếu với lời xin phép.
~~~

### K01 · Lõi trạng thái (tr. 74–77)

~~~text
Từ CP0–CP7, viết các hàm GDScript 4.4 trả chấp nhận/từ chối. Chặn lặp mẫu, puzzle sai, sao trước khi có quyền và xác nhận kết hai lần. Tạo ca thử và ghi kết quả thực.
~~~

### K02 · Lưu và khôi phục (tr. 78–79)

~~~text
Dùng hai slot luân phiên, schema, seq và kiểm tra phần thân. Làm hỏng bản mới trong thư mục QA và kiểm có đọc lại bản hợp lệ cũ. Thử cp ngoài miền và CP7 thiếu chủ đề.
~~~

### K03 · Tia tương tác (tr. 39–40, 73)

~~~text
Tạo cảnh thử có tường, sổ và gáo. Ray 1,8 m lấy va chạm đầu tiên. Thử nhặt qua tường, bấm liên tiếp, đóng menu khi còn giữ phím. Báo kết quả và điều kiện tái tạo.
~~~

### K04 · Kiểm tra hình 3D (tr. 92, 95)

~~~text
Chạy game, đi từ bàn tới bếp rồi lên thang và phòng trực. Chụp framebuffer ở từng vị trí. Kiểm hở sàn, tay cắt camera, kẹt bậc, đèn và chữ. Lặp đúng đường sau khi sửa.
~~~

### K05 · Đo thời lượng (tr. 6, 90)

~~~text
Tạo sheet cho tám người chơi mới. Đo từ nhận điều khiển đến credit, trừ pause. Tách các lượt kỹ thuật và lượt biết lời giải. Báo trung vị, khoảng và số lượt trong 30–45 phút.
~~~

### K06 · Kế hoạch sản xuất (tr. 84–89)

~~~text
Từ ba vai trò chính và lịch mười tuần, tính ngày công ròng sau dự phòng. Với mỗi việc trễ chỉ rõ phụ thuộc, asset có thể cắt và điều kiện cần giữ cho hai kết đúng nghĩa.
~~~

### K07 · Bàn giao GitHub (tr. 95, 98)

~~~text
Chuẩn bị source Godot, tài sản và thông tin bản quyền. Bỏ cache, save và test tạm. Kiểm checkout sạch, export Windows, chạy EXE và đối chiếu commit với nhánh repo private.
~~~

### A07 · Mặt đứng dãy nhà

Prompt ImageGen dùng để làm texture cho bản game.

~~~text
Use case: stylized-concept. Single original seamless-looking photorealistic game environment facade texture, a perfectly front-facing flat ORTHOGRAPHIC elevation of an aging anonymous Hanoi collective apartment building c.1990s, two full storeys and four narrow bays wide, full bleed rectangular landscape 3:2 albedo atlas. Entire image exclusively wall surface from edge to edge with no ground no sky no perspective vanishing lines. A quiet mismatched arrangement of aging warm ochre plaster, teal louvered shutters open at different angles, mottled paint, damp run-off, ventilating patterned grey breeze blocks, a simple brown drainpipe and modest handmade overhanging metal window cages, plants on sills, domestic curtains. Only one small dim tungsten window, cool blue twilight ambient, NO strong cast shadows, no dramatic spotlights. Realistic lived-in material grain appropriate for a 3D story game, no numbers lettering signs or people.
~~~

### A08 · Cành lá sân chung

Prompt ImageGen dùng để làm texture cho bản game.

~~~text
Use case: stylized-concept. A single isolated branching spray of a north Vietnamese broadleaf courtyard tree, a crooked woody brown branch supporting many dark green elliptical leaves, botanically plausible arrangement, semi-realistic photographic game vegetation texture atlas element, seen side-on, leaf tips spreading out horizontally in an organic irregular silhouette. Neutral soft daylight for a game billboard, no backplate, no container no vase no ground no shadow, true transparent background for alpha cutout. Landscape 3:2 composition with the entire spray contained in frame.
~~~

## Vòng hoàn thiện 1.1 (sau phản hồi người chơi)

### K08 · Hệ kinh dị gắn với máy ghi

~~~text
Thiết kế ba tình huống kinh dị: điềm báo sớm, không gian quen thuộc đổi khác khi quay lại, cao trào trong lối hẹp. Mỗi tình huống ghi rõ kích hoạt, dấu hiệu, cách người chơi phản ứng, hậu quả và cách hồi phục. Bóng phải nhìn thấy được: đặt quầng sáng lạnh bên trong thân để bóng thành hình bóng rõ trên nền tối. Chế độ hù nhẹ giữ nguyên manh mối và tiến độ.
~~~

### K09 · Mục tiêu, xác nhận và gợi ý

~~~text
Viết tám mục tiêu theo mẫu động từ + vật + nơi, mỗi mục có một câu xác nhận khi xong. Sổ tay có ba mức gợi ý. Mọi manh mối bắt buộc phải đọc được khi tắt tiếng.
~~~

### K10 · Sửa lỗi hình 3D

~~~text
Chạy bản Windows, chụp framebuffer ở sân, bếp, cầu thang, chiếu nghỉ, phòng trực và hiên. Tìm vật thể sai kích thước, mái cắt ngang sân, lưới lan can lệch trục và chữ bị nhòe. Sửa bằng hình khối thật, dựng lại và chụp lại cùng góc.
~~~

### K11 · Kiểm thử bằng phím và chuột thật

~~~text
Viết bot chỉ phát InputEventKey và InputEventMouseMotion qua Input.parse_input_event. Không set cờ, không dịch chuyển người chơi. Chạy đủ hai kết, một lượt QA (đáp sai, gợi ý, sửa lại, đi ngược, thoát rồi tiếp tục, làm hỏng bản lưu) và một lượt hù nhẹ tắt tiếng chữ to. Ghi nhật ký, đếm dòng lỗi.
~~~

### K12 · Đoạn gameplay và bàn giao

~~~text
Xuất đoạn gameplay ngắn bằng movie writer của Godot ở 960×540, 15 fps. Tính SHA-256 của EXE và PCK, đóng gói ZIP Windows x64, cập nhật hồ sơ thiết kế, báo cáo kiểm thử và bộ prompt.
~~~

### K13 · Âm thanh theo bus và định vị

~~~text
Tách bốn bus Ambience, Music, Voice, Foley đổ về Master và gán từng nguồn phát vào đúng bus. Thêm hai nguồn mưa định vị trên mái tôn ở hiên và mái sân để người chơi tìm đường bằng tai; mưa định vị phải hạ xuống khi có giọng đọc và tắt hẳn khi về màn hình chính. Âm của mối đe dọa vẫn phát định vị tại nơi không có nguồn.
~~~

### K14 · Không còn dòng lỗi trong nhật ký

~~~text
Mọi lượt chạy phải thoát sạch: dừng và bỏ stream của mọi nguồn phát trước khi thoát, và không đọc khoá cấu hình chưa có khi hồ sơ mới. Đếm dòng ERROR trong nhật ký của từng lượt; chỉ nhận bản phát hành khi tất cả bằng 0.
~~~
