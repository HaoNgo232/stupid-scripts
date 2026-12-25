# Personal scripts

Mấy script tiện tay cho máy cá nhân. Sửa trực tiếp trong repo này, git history là bản sao lưu.

## Danh sách

| File | Chức năng | Cách dùng |
|---|---|---|
| `shutdown_timer.bat` | Hẹn giờ tắt máy | Chạy, nhập số phút (1–999999), `Ctrl+C` để hủy. Hiển thị đồng hồ đếm ngược kèm thanh tiến độ; đổi màu theo mốc thời gian còn lại. Tắt cưỡng bức bằng `Stop-Computer -Force`. |
| `shutdown_timer.ps1` | Logic của `shutdown_timer.bat` | Phải nằm cùng thư mục với `shutdown_timer.bat`. |
| `screen_off.bat` | Tắt màn hình, giữ nguyên tiến trình | Chạy để tắt màn hình. Guard tự tắt lại nếu chuột/phím chỉ chạm nhẹ. |
| `screen_off.ps1` | Logic của `screen_off.bat` | Phải nằm cùng thư mục với `screen_off.bat`. |

### shutdown_timer — log đếm ngược

- Khung tiêu đề hiện số phút và giờ dự kiến tắt máy.
- Dòng trạng thái: `Con lai HH:MM:SS  [=====       ]  NN%`. Màu xanh bình thường, vàng khi còn ≤ 5 phút, đỏ khi còn ≤ 1 phút.

### screen_off — chỉnh độ nhạy

Sửa 2 số ở đầu `screen_off.ps1`:

- `ThresholdPx = 150`: chuột phải di chuyển quãng này (px) mới đánh thức màn hình. Tăng = khó bật hơn.
- `HoldMs = 1000`: giữ phím bất kỳ lâu hơn số ms này thì đánh thức.

Chạm nhẹ chuột, click lẻ, lăn nhẹ hoặc bấm phím lỡ đều bị tắt lại sau ~0,1 giây. Lưu ý phím lỡ vẫn có thể gõ vào ứng dụng đang mở.

## Quy ước bảo trì

- Thêm script mới vào thư mục này, ghi một dòng vào bảng trên.
- Mỗi thay đổi một commit nhỏ: `git add -A && git commit -m "..."`.
- Shortcut ngoài Desktop chỉ trỏ vào file trong repo này, không giữ bản copy rời.
- Backup xa: nên push repo này lên một remote private (GitHub/GitLab) hoặc để thư mục trong OneDrive.

## Shortcut Desktop

`shutdown_timer.lnk` → `shutdown_timer.bat`
`screen_off.lnk` → `screen_off.bat`
