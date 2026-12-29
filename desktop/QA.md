# VSS Desktop · Kiểm tra Beta 1

**Beta công khai chưa ký.** [Trang phát hành](https://github.com/xulytiengviet/VietSoundStudio/releases/tag/vss-0.1.0-beta.1) cung cấp SHA-256 và báo cáo của đúng hai tệp tải xuống. Không tắt tường lửa, Defender, SmartScreen hay Safe Browsing.

[Lần kiểm thử Windows trước khi hợp nhất](https://github.com/xulytiengviet/VietSoundStudio/actions/runs/52206259389) dùng ClamAV 1.5.5, dữ liệu số 28223. Kết quả không phát hiện mã độc trong 15 tệp x64 và 14 tệp x86, tính cả bộ cài. Hai bản qua kiểm thử cài, hủy, xuất WAV với quy tắc chặn kết nối đi, mở cửa sổ và gỡ trên Windows Server 2022. Defender chưa sẵn sàng hoặc dữ liệu cũ ở cả hai máy. Chưa xác nhận trên Windows 32 bit thực.

Sau khi hợp nhất, CI dựng và kiểm tra lại. Chỉ công bố khi cả hai kiến trúc qua kiểm thử và quét ClamAV, sau đó tải lại qua HTTPS để so khớp. Quét virus không bảo đảm an toàn tuyệt đối.

## Đợt thử cục bộ trước Beta · 28/12/2026

Trên Linux x86-64, đã tạo môi trường Python 3.12 sạch theo tệp khóa, kiểm tra SHA-256 của ba đầu vào chính và dùng ONNX checker kiểm tra đồ thị sau chuyển đổi. Mô hình Piper vi_VN-vais1000-medium v1.0.0 giảm từ 63.201.294 byte xuống 16.751.795 byte (73,49%). Có 132 bộ trọng số Conv và ConvTranspose được lượng tử hóa INT8. Bảng phát âm có 35.525 mục sinh theo quy tắc.

| Kiểm tra | Kết quả quan sát |
|---|---|
| Suy luận C++ thật với CPU ở 0,75 / 1,00 / 1,40 | 3,351 / 3,154 / 2,841 giây âm thanh, có tín hiệu và đúng thứ tự thời lượng trong lần đo này |
| Hủy, dữ liệu thiếu, ký tự không hỗ trợ, tốc độ ngoài phạm vi | Đúng mã trả về trong tests/smoke.py |
| Chuỗi nguồn 6.000 ký tự | Lập kế hoạch 600 đoạn, dừng trước suy luận. Chưa đo toàn bộ thời gian đọc 6.000 ký tự |
| WinForms C# qua Mono x64, DLL Linux và WAV | Ba lần liên tiếp đạt sau dựng, gồm thử hủy và đường dẫn Unicode. Không kiểm tra hình ảnh giao diện |
| Biên dịch chéo MinGW-w64, Mono C# và NSIS 3.11 | Tạo hai bộ cài QA có thư viện Visual C++ kèm theo |
| Giải nén bằng 7-Zip và kiểm tra bằng tests/verify-payload.py | So khớp byte và kiến trúc PE trên 13 tệp x64 và 12 tệp x86. Uninstall.exe do NSIS tạo riêng chưa được kiểm tra thực thi |

Một lần chạy Mono đã gặp SIGSEGV trong lúc dựng lại cùng thư mục và còn tệp .part. Chưa xác định nguyên nhân chính xác. Đã thay đổi cách cập nhật thư viện kiểm thử Linux và tách thời điểm dựng với chạy thử. Cần tiếp tục kiểm tra kết thúc đột ngột và cài đè khi ứng dụng đang chạy trên Windows.

| Bản thử cục bộ chưa ký | Byte | SHA-256 |
|---|---:|---|
| x64 | 19.846.904 | `745ed33ecb3828b5d1e7b06f22b21382025181f2add5377727c240a8edc081bb` |
| x86 | 19.316.222 | `2bf5ba2d676414c65a040142f9ba4398636f1e585c4ee45c5e1a6c7d6c683bfe` |

Các mã băm chỉ nhận diện hai gói nội bộ ở trên. Dựng lại bằng MSVC hoặc ký số sẽ tạo mã băm khác.

## Các hạng mục còn lại cho bản ổn định

- [ ] Kiểm tra giấy phép mô hình, thư viện và quyền phân phối. Rà soát thông báo an toàn của các phiên bản phụ thuộc và lập danh mục thành phần thực tế.
- [ ] Chạy trên Windows 10 x86, Windows x64 và WOW64. Kiểm tra DPI, bàn phím, phát âm, hủy, hết dung lượng, mất điện, cài đè và bảo toàn WAV sau gỡ. Xác minh chạy khi ngắt mạng từ lần mở đầu tiên và theo dõi kết nối.
- [ ] Ký Authenticode có dấu thời gian cho ứng dụng và DLL riêng trước khi đóng gói. Ký bộ cài cuối cùng bằng chứng thư của nhà phát hành. Xác minh các DLL bên thứ ba đúng nguồn.
- [ ] Trên máy QA có Defender hoạt động, chạy tests/check-release.ps1 với -Setup, -Payload và -PublisherThumbprint. Đối chiếu thư mục đầu vào với nội dung giải nén từ đúng tệp phát hành. Lưu báo cáo, phiên bản cơ sở dữ liệu và SHA-256 sau ký.
- [ ] Kiểm tra tải tệp đã ký qua HTTPS bằng Chrome, kiểm tra SmartScreen với tùy chọn bảo vệ mặc định. Nếu có cảnh báo, tạm dừng phát hành và xử lý nguyên nhân hoặc yêu cầu nhà cung cấp xem xét báo nhầm.

Bản ổn định chưa được phát hành. Các kiểm tra trên chỉ có giá trị cho đúng phiên bản, thời điểm và máy thử.
