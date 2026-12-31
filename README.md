# Thiết kế IP SPI Slave nhận lệnh từ SPI Master trên FPGA Arty A7-35T

**Đề tài 40 · Thiết kế hệ thống nhúng**

Nhập `SEND A5` trên terminal để MicroBlaze yêu cầu SPI Master phát một byte. Tín hiệu đi từ cổng JA qua ba dây nối sang JD trên cùng bo mạch. MicroBlaze đọc byte từ SPI Slave qua AXI4-Lite, so sánh với dữ liệu đã gửi rồi in kết quả qua UART.

```text
PC ── USB-UART ── MicroBlaze ── AXI4-Lite ──┬── spim_ip (TX) ── JA
                                            └── spis_ip (RX) ←─ JD
                                    JA ── CS_n, SCLK, MOSI ──→ JD
```

Mỗi khung truyền 8 bit, bit cao trước, theo SPI Mode 0 (CPOL = 0, CPHA = 0). Slave lấy mẫu ở cạnh lên của SCLK khi CS_n ở mức thấp. Hệ thống truyền một chiều qua MOSI. Với clock 100 MHz và HALF_PERIOD bằng 50, SCLK danh định là 1 MHz.

## Báo cáo đề tài 40

[Bản nộp PDF, 20 trang](Nguy%E1%BB%85n%20V%C4%83n%20H%C3%B9ng_DT070121.pdf) · [Mã nguồn LaTeX và hình ảnh](Bao_cao_De_tai_40_DT070121_Ban_nop_LaTeX.zip)

## Cấu trúc dự án

| Thành phần | Nội dung |
|---|---|
| [SPI_END](SPI_END/) | Lõi VHDL phát, nhận và [testbench liên kết](SPI_END/SPI_END.srcs/sim_1/new/tb_spi_link.vhd) |
| [spim_ip_2_0](IP/spim_ip_2_0/) | SPI Master có giao diện điều khiển AXI4-Lite |
| [spis_ip_1_0](IP/spis_ip_1_0/) | SPI Slave, bộ đệm một byte và các cờ trạng thái |
| [SPI_DEMO](SPI_DEMO/) | Dự án Vivado tích hợp MicroBlaze, AXI UART Lite, hai IP SPI và tệp XSA |
| [helloworld.c](SPI_DEMO/SPI_demo/src/helloworld.c) | Chương trình Vitis xử lý lệnh UART, điều khiển IP và kiểm tra kết quả |

## Chạy trên bo mạch

Dùng Vivado và Vitis 2022.2, Digilent Arty A7-35T, cáp USB dữ liệu và ba dây jumper. Nên tải dự án vào đường dẫn ngắn, không dấu, chẳng hạn `C:/FPGA/spi`.

### 1. Nối JA với JD

Ngắt nguồn trước khi đấu dây. Dùng số chân Pmod trong [spi_pmod.xdc](SPI_DEMO/SPI_DEMO.srcs/constrs_1/imports/lab8_sources/spi_pmod.xdc).

| Tín hiệu | JA phát | JD nhận |
|---|---|---|
| CS_n | JA1 (G13) | JD1 (D4) |
| MOSI | JA2 (B11) | JD2 (D3) |
| SCLK | JA4 (D12) | JD4 (F3) |

Hai IP cùng dùng một bo mạch nên chỉ cần ba dây tín hiệu. Để trống chân nguồn và chân MISO.

### 2. Mở dự án Vitis 2022.2 có sẵn

Trong workspace mới, chọn **File → Import → General → Existing Projects into Workspace**. Chọn thư mục [SPI_DEMO](SPI_DEMO/) làm thư mục gốc, bật tìm dự án lồng nhau nếu cần và nhập cả ba dự án.

| Dự án | Vai trò |
|---|---|
| [design_1_wrapper](SPI_DEMO/design_1_wrapper/) | Platform MicroBlaze, tệp XSA, bitstream và cấu hình BSP standalone |
| [SPI_demo_system](SPI_DEMO/SPI_demo_system/) | Liên kết ứng dụng với platform |
| [SPI_demo](SPI_DEMO/SPI_demo/) | Ứng dụng điều khiển SPI qua UART |

Build **design_1_wrapper** trước để tạo BSP và tệp XPFM. Cấu hình gốc lưu đường dẫn tuyệt đối `C:/Vitis_IDE/SPI_DEMO`. Nếu Vitis báo thiếu platform, chọn lại tệp `design_1_wrapper/export/design_1_wrapper/design_1_wrapper.xpfm` vừa tạo trong cấu hình dự án hệ thống. Sau đó build **SPI_demo_system** và thực hiện bước 4–5 bên dưới.

### 3. Tạo lại ứng dụng từ XSA nếu cần và nạp lên bo mạch

1. Kết nối USB. Tạo workspace Vitis mới và tạo Platform Project từ [design_1_wrapper_vitis.xsa](SPI_DEMO/design_1_wrapper_vitis.xsa). Tệp này đã chứa bitstream.
2. Chọn bộ xử lý `microblaze_0`, hệ điều hành `standalone` và build platform. Kiểm tra stdin và stdout của BSP dùng `axi_uartlite_0`.
3. Tạo Application Project với mẫu **Empty Application**, nhập các tệp trong [SPI_demo/src](SPI_DEMO/SPI_demo/src/) và build. Chỉ giữ một hàm main và một linker script.
4. Mở Serial Terminal ở cổng COM của bo mạch, chọn **115200 baud, 8N1**, tắt flow control. Nạp bitstream bằng **Program FPGA**, sau đó chạy ứng dụng trên phần cứng qua JTAG.
5. Nhập từng lệnh dưới đây và nhấn Enter. Lệnh `SEND XX` nhận hai chữ số hex từ 00 đến FF.

```text
> SEND 06
TX = 0x06
RX = 0x06 [OK]
> SEND A5
TX = 0xA5
RX = 0xA5 [OK]
> OVERRUN
TX = 0x06
TX = 0xA5
STATUS = 0x03, RX_DATA = 0x06
PASS: OVERRUN, first byte retained
```

## Kiểm thử lỗi

Trước mỗi phép thử ngắt dây, chỉ ngắt đường tín hiệu cần kiểm tra. Khôi phục đủ ba dây trước khi thử OVERRUN.

| Điều kiện | Lệnh | Kết quả đã quan sát |
|---|---|---|
| Ngắt CS_n | `SEND 06` | Phần mềm báo TIMEOUT vì không nhận được khung |
| Ngắt SCLK | `SEND 06` | Slave báo FRAME_ERROR do khung không có đủ 8 cạnh lên |
| Ngắt MOSI | `SEND 06` | Điện trở kéo xuống khiến RX đọc 0x00. Phần mềm báo DATA_MISMATCH |
| Giữ nguyên dây, gửi hai khung trước khi xóa READY | `OVERRUN` | READY và OVERRUN cùng bật. Byte đầu 0x06 được giữ lại |

## Mô phỏng và tạo lại phần cứng

- **Mô phỏng hai lõi** — Mở [SPI_END.xpr](SPI_END/SPI_END.xpr), chọn `tb_spi_link` làm simulation top và chạy **Run Behavioral Simulation → Run All**. Kiểm tra hai thông báo PASS cho 0x06 và 0xA5. Nếu Vivado báo thiếu `../ip_repo/component.xml` của lần đóng gói cũ, có thể tạo dự án mô phỏng trống, thêm hai tệp trong [sources_1/new](SPI_END/SPI_END.srcs/sources_1/new/) và testbench trong [sim_1/new](SPI_END/SPI_END.srcs/sim_1/new/).
- **Tạo lại bitstream** — Cài board files Arty A7-35T và mở [SPI_DEMO.xpr](SPI_DEMO/SPI_DEMO.xpr). Trong **Settings → IP → Repository**, thay đường dẫn cũ `../ip_repo` bằng thư mục [IP](IP/) của bản tải về. Kiểm tra IP Catalog nhận đúng `spim_ip:2.0` và `spis_ip:1.0`.
- Mở `design_1`, chạy **Validate Design**, tạo lại output products và HDL wrapper nếu cần. Chọn **Generate Bitstream → File → Export → Export Hardware**, bật **Include bitstream**. Cập nhật XSA trong Vitis rồi build lại platform và ứng dụng.

## Thanh ghi AXI4-Lite

Các offset tính theo byte, cộng với địa chỉ cơ sở của từng IP. Khi thay đổi thiết kế, dùng địa chỉ trong `xparameters.h` của BSP mới.

| Offset | Master (0x44A10000) | Slave (0x44A00000) |
|---|---|---|
| 0x00 | TX_DATA [7:0] | RX_DATA [7:0] |
| 0x04 | CTRL, bit 0 START | STATUS, bit 0 READY, bit 1 OVERRUN, bit 2 FRAME_ERROR |
| 0x08 | STATUS, bit 0 BUSY, bit 1 DONE | CLEAR, ghi 1 vào bit cần xóa |
| 0x0C | — | RX_COUNT, số khung hợp lệ |

Chờ BUSY về 0 trước khi ghi START. Đọc RX_DATA vẫn giữ cờ READY. Sau khi xử lý byte, phần mềm ghi CLEAR để cho phép nhận byte tiếp theo.
