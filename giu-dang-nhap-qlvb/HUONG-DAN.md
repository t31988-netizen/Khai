# Giữ đăng nhập trang Quản lý văn bản Lai Châu

Cứ 10 phút, script mở trang `https://qlvb.laichau.gov.vn/qlvbdh_lcu/main?lang=vi`
trong **Chrome** (cửa sổ mới, dùng chung phiên đăng nhập), đợi 20 giây
cho trang tải, rồi tự đóng đúng cửa sổ vừa mở. Như vậy máy chủ thấy có thao tác và
không đăng xuất bạn.

## Cài đặt (trên máy Windows)
1. Chép cả thư mục `giu-dang-nhap-qlvb` về máy, ví dụ `C:\GiuDangNhapQLVB`.
2. Mở Chrome, đăng nhập trang QLVB, **để Chrome mở**.
3. Nhấp đúp `cai-dat-lich.bat`. Thế là xong.

- Chạy thử ngay: `schtasks /Run /TN "GiuDangNhapQLVB"`
- Xem nhật ký: file `giu-dang-nhap.log` cùng thư mục.
- Gỡ lịch: nhấp đúp `go-lich.bat`.

## Lưu ý
- Chrome đang đóng thì bỏ qua (mở lại sẽ mất phiên nếu web dùng cookie phiên).
- Chỉ chạy khi bạn đang đăng nhập Windows; máy ngủ/khóa phiên thì không chạy.
- Mặc định chạy cho **mọi hồ sơ Chrome** trên máy. Muốn giới hạn: sửa dòng
  `[string[]]$Profiles = @()` thành ví dụ `@('Default','Profile 1')`
  (tên hồ sơ xem ở `chrome://version`, mục *Profile Path*).

- **Thêm trang web khác**: trong `giu-dang-nhap.ps1`, thêm địa chỉ vào danh sách
  `$Urls`, mỗi trang một dòng, cách nhau bằng dấu phẩy. Các trang mở thành các tab
  trong cùng một cửa sổ rồi đóng cùng lúc. Bạn phải đăng nhập sẵn từng trang trong Chrome.

## Cài nhanh
Mở PowerShell, dán toàn bộ nội dung `cai-dat-nhanh.ps1`, Enter.
Script được cài vào `%LOCALAPPDATA%\GiuDangNhapQLVB`.
