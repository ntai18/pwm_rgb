# PWM Điều Khiển LED RGB (Mixing Màu) — Arty A7-35T

Repository lưu trữ mã nguồn thiết kế FPGA và báo cáo môn **Thực tập cơ sở 2** (Đề tài số 50).

- **Trường / Khoa:** Học viện Kỹ thuật Mật mã — Khoa Điện tử Viễn thông
- **Sinh viên thực hiện:** Nguyễn Văn Tài (`DT070140` — Lớp `L01`)
- **Phần cứng & Công cụ:** Board **Digilent Arty A7-35T**  · **Xilinx Vivado 2019.2** · 

📄 **Báo cáo chi tiết đề tài:** [**`Bao_cao_TTCS2_PWM_LED_RGB.pdf`**](./Bao_cao_TTCS2_PWM_LED_RGB.pdf)

---

https://github.com/ntai18/pwm_rgb/issues?q=is%3Aissue+state%3Aopen

[Ảnh demo](https://github.com/ntai18/pwm_rgb/issues?q=is%3Aissue+state%3Aopen)
## Giới thiệu chung

Đề tài thiết kế mạch số mức RTL bằng Verilog để điều khiển trộn màu cộng cho LED RGB `LD0` trên board Arty A7-35T bằng kỹ thuật điều chế độ rộng xung (**PWM 8-bit**, tần số **~996,5 Hz** từ xung nhịp hệ thống `100 MHz`, giới hạn độ rộng xung tối đa `50%` theo khuyến nghị của Digilent):

- **Chế độ chỉnh tay (`SW0 = 0`):** Sử dụng các nút nhấn `BTN0`, `BTN1`, `BTN2` (đã qua đồng bộ 2 Flip-Flop và chống dội phím `10 ms`) để thay đổi độc lập 5 mức độ sáng cho 3 kênh Đỏ – Lục – Lam, tạo được **125 tổ hợp màu**.
- **Chế độ tự động (`SW0 = 1`):** Tự động chuyển màu mượt liên tục qua 6 pha (`Đỏ → Vàng → Lục → Cyan → Lam → Tím → Đỏ`) với chu kỳ khoảng **3,84 giây/vòng**.
- **Reset & Hiển thị trạng thái:** Nút `BTN3` đưa hệ thống về trạng thái ban đầu; 4 LED đơn `LD4–LD7` báo kênh màu đang hoạt động và chế độ hiện hành.

Toàn bộ cơ sở lý thuyết, sơ đồ khối, phân tích tham số, kết quả mô phỏng dạng sóng và thực nghiệm trên board được trình bày đầy đủ trong [**Báo cáo Thực tập cơ sở 2 (PDF)**](./Bao_cao_TTCS2_PWM_LED_RGB.pdf) *(bao gồm cả nội dung file ràng buộc chân XDC ở Phụ lục C)*.


![Ảnh chạy thực tế trên board Arty A7-35T](![Uploading image.png…])

## Hướng dẫn chạy nhanh

1. Mở project [`pwm_rgb.xpr`](./pwm_rgb.xpr) bằng **Vivado 2019.2** (đảm bảo đã thêm file ràng buộc chân `arty_a7_35_rgb.xdc` — nội dung ở Phụ lục C của báo cáo).
2. **Mô phỏng:** Chọn *Run Simulation → Run Behavioral Simulation*, sau đó bấm **Run All** (hoặc gõ `run all` trong Tcl Console) để xem kết quả `KET QUA: PASS`.
3. **Nạp mạch:** Chạy *Run Synthesis → Run Implementation → Generate Bitstream*, kết nối board Arty A7-35T qua cổng USB-JTAG và nạp file `.bit` bằng *Hardware Manager*.
