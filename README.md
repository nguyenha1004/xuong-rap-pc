# Xưởng Ráp PC

Game giả lập build PC 3D cho người mới, làm bằng **Godot 4.5** và **GDScript**.

Người chơi nhận đơn hàng từ khách, chọn linh kiện trong ngân sách, kiểm tra độ tương thích, rồi tự tay lắp ráp trên mô hình 3D theo đúng trình tự ngoài đời. Mỗi bước làm sai đều có giải thích hậu quả thật. Game có sẵn thư viện kiến thức phần cứng bằng tiếng Việt.

Dự án làm để học và chia sẻ miễn phí cho cộng đồng.

![Màn hình chính](docs/man-hinh-chinh.png)

| Chọn linh kiện | Lắp ráp 3D |
|---|---|
| ![Chọn linh kiện](docs/chon-linh-kien.png) | ![Lắp ráp](docs/lap-rap.png) |

## Có gì trong game

- **5 đơn hàng:** máy văn phòng, gaming eSports, gaming 2K, dựng phim 4K, và chế độ tự do.
- **132 linh kiện** thuộc 8 nhóm: CPU, mainboard, RAM, VGA, ổ cứng, tản nhiệt, nguồn, case. Mỗi linh kiện có thông số, ưu và nhược điểm.
- **Kiểm tra tương thích tự động:** socket, DDR4/DDR5, kích thước main, chiều dài VGA, chiều cao tản, radiator, công suất và đầu cắm nguồn, nguồn SFX, VRM, nghẽn CPU/VGA…
- **Lắp ráp 3D 14–16 bước:** trả lời câu hỏi tình huống, rồi nhấp vào vùng phát sáng trên mô hình để linh kiện bay vào đúng chỗ. Các bước tự thay đổi theo cấu hình (socket LGA hay PGA, tản khí hay AIO, ổ NVMe hay SATA…).
- **Chấm điểm:** hạng S–D, FPS ước tính ở 1080p/2K/4K, nhiệt độ CPU, mức tải nguồn, và bài học rút ra từ lỗi đã mắc.
- **13 bài kiến thức phần cứng:** cách đọc tên CPU/VGA, so sánh các dòng sản phẩm, quy trình lắp ráp, xử lý máy không lên hình, thuật ngữ.

> Giá và hiệu năng là **ước lượng minh họa** để so sánh tương đối, không phải benchmark thật. Hãy cập nhật giá trong `data/parts.json` theo thị trường.

## Cách mở dự án

1. Tải **Godot 4.5** (hoặc mới hơn) bản *Standard* tại [godotengine.org/download](https://godotengine.org/download). Không cần cài đặt, giải nén là chạy được.
2. Mở Godot, bấm **Import**, chọn file `project.godot` trong thư mục này.
3. Bấm nút **Run Project** (▶) ở góc trên bên phải, hoặc phím **F5**.

Lần mở đầu tiên Godot sẽ mất vài giây để nhập font và biểu tượng.

**Điều khiển trong màn lắp ráp:** kéo chuột trái hoặc phải để xoay mô hình, lăn chuột để phóng to/thu nhỏ, nhấp vào vùng màu cam để lắp linh kiện.

## Cấu trúc dự án

```
project.godot              Cấu hình dự án (renderer Compatibility để chạy được cả bản web)
scenes/main.tscn           Cảnh chính duy nhất: thế giới 3D + lớp giao diện
data/
  parts.json               132 linh kiện: thông số, giá, ưu/nhược điểm
  missions.json            5 đơn hàng và mục tiêu
  learn.json               13 bài kiến thức (định dạng BBCode)
scripts/
  game.gd                  Autoload "Game": dữ liệu, trạng thái, luật tương thích, hiệu năng, chấm điểm
  steps.gd                 Sinh các bước lắp ráp và câu hỏi theo cấu hình
  ui.gd                    Bảng màu, font, hàm tạo nút/khung/nhãn dùng chung
  main.gd                  Chuyển đổi giữa các màn hình
  rig/rig.gd               Mô hình 3D chiếc PC dựng bằng khối hình cơ bản + vùng nhấp
  rig/orbit_camera.gd      Camera xoay quanh mô hình
  screens/                 5 màn hình: chọn đơn hàng, chọn linh kiện, lắp ráp, kết quả, kiến thức
tests/smoke_test.gd        Bài kiểm tra tự động chơi hết game với 5 cấu hình
assets/fonts/              Font Be Vietnam Pro và Chakra Petch (hỗ trợ đầy đủ tiếng Việt)
```

Giao diện được dựng hoàn toàn bằng code trong `scripts/screens/`, nên đọc một file là hiểu cả màn hình, không phải lần qua nhiều cảnh `.tscn`.

## Lộ trình học gợi ý

Nên đọc code theo thứ tự này:

1. **`scripts/game.gd`:** bắt đầu từ hàm `check()`. Mỗi khối `if` là một luật tương thích, viết đúng như cách người build PC suy nghĩ.
2. **`data/parts.json`:** xem cấu trúc một linh kiện, rồi đối chiếu với cách `check()` dùng các trường đó.
3. **`scripts/steps.gd`:** cách sinh câu hỏi khác nhau theo cấu hình.
4. **`scripts/screens/picker_screen.gd`:** cách dựng giao diện bằng code và cập nhật khi dữ liệu đổi.
5. **`scripts/rig/rig.gd`:** cách dựng mô hình 3D bằng `BoxMesh`, `CylinderMesh`, cách làm hiệu ứng bằng `Tween`, và cách kiểm tra cú nhấp chuột trúng vật thể 3D.

### Bài tập tự làm

Xếp từ dễ đến khó:

1. **Thêm một linh kiện mới:** mở `data/parts.json`, chép một linh kiện có sẵn, đổi `id`, tên và thông số. Chạy game là thấy ngay.
2. **Thêm một luật tương thích:** ví dụ cảnh báo khi RAM có tản cao đi cùng tản tháp đôi. Viết thêm một khối `if` trong `check()`.
3. **Thêm một đơn hàng:** thêm vào `data/missions.json`. Nếu cần mục tiêu mới, thêm nhánh trong `goal_test()` và `goal_value()`.
4. **Thêm một bước lắp ráp:** ví dụ "Đi dây gọn gàng" trong `steps.gd`.
5. **Thêm âm thanh:** tiếng "tách" khi lắp RAM, tiếng quạt khi khởi động. Gợi ý: dùng node `AudioStreamPlayer`.
6. **Thay khối hình bằng mô hình thật:** dựng mô hình bằng [Blender](https://www.blender.org/) (miễn phí), xuất file `.glb`, kéo vào dự án và thay trong `rig.gd`. Có thể dùng mô hình giấy phép CC0 trên [Poly Haven](https://polyhaven.com/) hoặc Sketchfab (nhớ ghi nguồn nếu giấy phép yêu cầu).
7. **Kéo thả linh kiện:** thay cơ chế "nhấp vùng sáng" bằng kéo linh kiện từ khay vào đúng vị trí.

### Tài liệu học Godot

- [Tài liệu chính thức của Godot](https://docs.godotengine.org/), nên bắt đầu bằng mục *Getting Started* và *Your first 3D game*.
- [GDScript reference](https://docs.godotengine.org/en/stable/tutorials/scripting/gdscript/gdscript_basics.html)

## Chạy bài kiểm tra tự động

Bài kiểm tra chơi hết game với 5 cấu hình khác nhau (có cả ITX, AIO, HDD, không VGA), mô phỏng cú nhấp chuột vào mô hình 3D, và báo lỗi nếu có bước nào hỏng:

```bash
godot --path . -s tests/smoke_test.gd
```

Thêm `-- --shots` vào cuối để lưu ảnh chụp màn hình vào `tests/screenshots/`.

## Xuất bản để chia sẻ

### Bản chơi trên web (đăng lên itch.io)

1. Trong Godot: **Editor › Manage Export Templates › Download and Install** (chỉ làm một lần).
2. **Project › Export**, chọn preset **Web** (đã cấu hình sẵn), bấm **Export Project**. Bản xuất nằm ở `build/web/`.
3. Nén toàn bộ nội dung thư mục `build/web/` thành file `.zip`.
4. Tạo tài khoản [itch.io](https://itch.io/) (miễn phí), tạo dự án mới, chọn *Kind of project: HTML*, tải file `.zip` lên và tích *This file will be played in the browser*.

Preset Web đã tắt *Thread Support* để chạy được trên itch.io mà không cần cấu hình thêm.

### Bản Windows

Chọn preset **Windows** trong cửa sổ Export. Bản xuất là một file `.exe` duy nhất trong `build/windows/`.

### Đưa mã nguồn lên GitHub

Thư mục đã có `.gitignore` bỏ qua bộ nhớ đệm `.godot/` và bản xuất `build/`. Tạo repository trên GitHub rồi đẩy toàn bộ thư mục lên để mọi người cùng xem và đóng góp.

## Giấy phép

- Mã nguồn: **MIT** (xem `LICENSE`). Ai cũng được dùng, sửa và chia sẻ lại, kể cả mục đích thương mại, miễn giữ lại thông báo bản quyền.
- Font Be Vietnam Pro và Chakra Petch: **SIL Open Font License 1.1** (xem `assets/fonts/OFL-*.txt`).
- Tên sản phẩm (Intel, AMD, NVIDIA…) chỉ dùng để mô tả linh kiện cho mục đích giáo dục, thuộc về chủ sở hữu tương ứng.
