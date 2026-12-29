# VietSoundStudio Desktop 0.1.0

**[Tải Beta 1 chưa ký cho Windows x64 và x86](https://github.com/xulytiengviet/VietSoundStudio/releases/tag/vss-0.1.0-beta.1)** · [Hướng dẫn cài đặt và giới hạn](BETA.md). Xem [kết quả kiểm tra](QA.md) và [nghe mẫu tiếng Việt](tests/vi.wav).

VSS chuyển văn bản tiếng Việt thành WAV ngay trên CPU. Mô hình VAIS1000 và bảng phát âm nằm trong gói cài. Khi sử dụng, ứng dụng không cần tài khoản, API, trình duyệt, Python hoặc Node.js. Máy đích cần Windows 10 có .NET Framework 4.8 trở lên hoặc Windows 11. Mục tiêu của x86 là Windows 10 32 bit và chế độ WOW64 trên Windows 64 bit.

## Cách dùng

1. Nhập tối đa 6.000 ký tự ở **Soạn nội dung**. Chữ số được đọc từng số. Viết số tiền, ngày tháng và chữ viết tắt thành lời nếu cần cách đọc cụ thể.
2. Chọn tốc độ từ 0,65 đến 1,50. **Nghe thử** đọc tối đa 240 ký tự đầu, hoặc một câu mẫu khi chưa nhập nội dung.
3. **Xuất WAV** lưu tệp PCM mono 16 bit 22.050 Hz trong thư mục Nhạc của Windows, bên trong VietSoundStudio. **Dừng** ngắt phát hoặc hủy tổng hợp sau đoạn hiện tại.
4. Chọn bản ghi trong danh sách 100 tệp gần nhất để nghe lại. **Mở thư mục** hiển thị toàn bộ WAV. Gỡ phần mềm giữ lại bản ghi của người dùng.

Có một giọng Việt, chưa hỗ trợ tiếng Anh, nhân bản giọng hoặc bộ lọc vùng miền. Từ ngoài bảng được đánh vần nếu có thể. Các tên riêng và từ vay mượn có thể đọc sai. Tốc độ là tham số độ dài của bộ tổng hợp, thời lượng thực còn phụ thuộc khoảng nghỉ. Tệp nghe thử nằm trong thư mục tạm và được xóa khi tạo lần tiếp theo hoặc thoát bình thường. Tệp tạm có thể còn lại sau khi ứng dụng gặp sự cố.

## Kiến trúc

| Thành phần | Công việc |
|---|---|
| C++17 | Đọc bảng âm, chia câu, suy luận ONNX Runtime CPU theo đoạn và trả PCM qua callback |
| WinForms C# | Chuẩn hóa Unicode, điều khiển, nghe thử, ghép WAV theo luồng và đổi tên sau khi ghi xong |
| TypeScript | Sinh danh sách cách viết âm tiết tiếng Việt ở bước dựng |
| Python | Tạo biểu tượng VSS, chuyển cách đọc eSpeak NG thành ID và lượng tử hóa trọng số theo kênh |
| NSIS | Cài theo tài khoản hiện hành, tạo lối tắt Start, đăng ký gỡ cài đặt, không tải thêm tệp |

Dữ liệu INT8 được giải lượng tử để tính toán. Mức tiết kiệm dung lượng trên đĩa không dự báo mức tiết kiệm RAM hay thời gian chạy. Bảng âm tiết được dựng bằng quy tắc, không phải từ điển các từ có nghĩa.

## Dựng và kiểm tra bản Beta

Dùng quy trình [VSS desktop QA](../.github/workflows/vss-desktop.yml) hoặc thực hiện hai giai đoạn dưới đây. Khâu dựng cần mạng để tải các đầu vào đã khóa phiên bản. Không chạy tệp trong thư mục build khi đang dựng lại.

Trên Linux x86-64 với Python 3.12, Node.js 22, npm và g++ từ thư mục desktop, chạy

```sh
python3.12 -m venv build/venv
. build/venv/bin/activate
python -m pip install --only-binary=:all: --require-hashes -r tools/requirements.txt
bash prepare.sh
```

Chuyển build/assets, build/VSS.ico, build/ort/build/native/include và hai thư mục build/ort/runtimes/win-*/native sang cùng đường dẫn tương đối ở máy dựng Windows. Dùng Visual Studio 2022 C++ với Windows SDK, .NET Framework 4.8, PowerShell 7 và NSIS 3 Unicode. Chạy mỗi kiến trúc trong một tiến trình riêng.

```powershell
pwsh -File ./build-windows.ps1 -Arch x64
pwsh -File ./build-windows.ps1 -Arch x86
```

Trong GitHub Actions, tác vụ signatures cập nhật cơ sở dữ liệu qua FreshClam. Trên Windows, tests/scan.ps1 kiểm tra gói và quét virus trước khi tests/windows.ps1 thử cài đặt, tạo WAV, khởi động cửa sổ và gỡ cài đặt. Mỗi bước yêu cầu thư mục RUNNER_TEMP riêng như trong quy trình CI. Chỉ chạy thử trên máy ảo sạch. Kiểm tra thủ công trên Windows 32 bit riêng vì môi trường Windows CI chạy hệ điều hành 64 bit.

## Quyền sử dụng

Phần mã do **Dai-Long Ngo-Hoàng (Long Ngo)** viết mới trong thư mục này dùng [MIT](LICENSE). Mã, nhận diện, tài liệu và bộ cài Soft Việt Digital bên ngoài thư mục này giữ [điều khoản gốc](../LICENSE). VSS triển khai độc lập quy trình soạn, nghe và lưu WAV. Gói cài VSS không chứa phần mềm gốc. Mô hình, dữ liệu và thư viện phụ thuộc có điều khoản riêng trong [NOTICE.txt](NOTICE.txt). Trước khi phân phối cần xác nhận quyền đóng gói các thành phần Microsoft và mô hình đã chuyển đổi.
