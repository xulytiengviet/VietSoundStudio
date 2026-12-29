# VietSoundStudio 0.1.0 Beta 1

**Bản thử nghiệm công khai chưa ký Authenticode.** Chrome và Windows có thể cảnh báo hoặc chặn tải. Giữ nguyên các tính năng bảo vệ. Nếu gặp cảnh báo, dừng cài đặt và [báo lỗi](https://github.com/xulytiengviet/VietSoundStudio/issues) kèm nội dung cảnh báo đã loại bỏ thông tin riêng tư.

## Tải bộ cài

| Windows | Tệp cài đặt | Kết quả ClamAV |
|---|---|---|
| x64 · khuyến nghị trên Windows 10/11 Intel hoặc AMD 64 bit | [VSS-0.1.0-beta.1-x64-Setup.exe](https://github.com/xulytiengviet/VietSoundStudio/releases/download/vss-0.1.0-beta.1/VSS-0.1.0-beta.1-x64-Setup.exe) | [Báo cáo x64](https://github.com/xulytiengviet/VietSoundStudio/releases/download/vss-0.1.0-beta.1/scan-x64.txt) |
| x86 · ứng dụng 32 bit, đã kiểm tra qua WOW64 | [VSS-0.1.0-beta.1-x86-Setup.exe](https://github.com/xulytiengviet/VietSoundStudio/releases/download/vss-0.1.0-beta.1/VSS-0.1.0-beta.1-x86-Setup.exe) | [Báo cáo x86](https://github.com/xulytiengviet/VietSoundStudio/releases/download/vss-0.1.0-beta.1/scan-x86.txt) |

Cần .NET Framework 4.8 trở lên. Tải một tệp EXE phù hợp. Mở PowerShell trong thư mục tải xuống và so sánh kết quả với [SHA256SUMS.txt](https://github.com/xulytiengviet/VietSoundStudio/releases/download/vss-0.1.0-beta.1/SHA256SUMS.txt). Dừng nếu mã không khớp.

```powershell
Get-FileHash .\VSS-0.1.0-beta.1-*-Setup.exe -Algorithm SHA256
```

Cài theo tài khoản Windows hiện tại. Mở **VietSoundStudio** trong Start, nhập nội dung và chọn **Nghe thử** hoặc **Xuất WAV**. Tệp nằm trong thư mục Nhạc của Windows, bên trong VietSoundStudio. Gỡ trong phần Ứng dụng của Windows sẽ giữ lại các bản ghi.

## Phạm vi bản Beta

- Một giọng Việt VAIS1000, chạy CPU, mô hình 16,75 MB với trọng số tích chập INT8. Bộ cài đã có mô hình và thư viện C++. Không cần API, GPU hoặc tải thêm giọng.
- Đọc tối đa 6.000 ký tự, tốc độ 0,65–1,50, WAV mono 22.050 Hz 16 bit. Số đọc theo từng chữ số. Tên riêng và từ vay mượn có thể phát âm sai. Chưa có nhân bản giọng.
- Kiểm thử tự động trên Windows Server 2022 gồm cài, hủy, tạo WAV với quy tắc chặn kết nối đi của ứng dụng, mở cửa sổ và gỡ cài đặt. Chưa xác nhận Windows 10 32 bit thực hoặc mọi cấu hình máy người dùng.
- ClamAV quét tệp cài và các tệp giải nén. Báo cáo chỉ áp dụng cho tệp, phiên bản cơ sở dữ liệu và thời điểm thử. Chưa có xác nhận của Microsoft Defender, SmartScreen hoặc Chrome Safe Browsing.

[Mẫu giọng](https://github.com/xulytiengviet/VietSoundStudio/blob/vss-0.1.0-beta.1/desktop/tests/vi.wav) · [Giấy phép mã VSS mới](https://github.com/xulytiengviet/VietSoundStudio/blob/vss-0.1.0-beta.1/desktop/LICENSE) · [Thành phần bên thứ ba](https://github.com/xulytiengviet/VietSoundStudio/blob/vss-0.1.0-beta.1/desktop/NOTICE.txt)

Dai-Long Ngo-Hoàng (Long Ngo). Phần mềm Soft Việt Studio gốc có điều khoản riêng.
