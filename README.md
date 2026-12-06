# Sike Hub — GetKeyHub

Hub Blox Fruits 1 file + hệ khoá key.

## Dùng nhanh

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/tvinh19122012-boop/GetKeyHub/main/SIKE_HUB_with_key.lua"))()
```

Nhập key → vào hub. Key đã dùng rồi thì lần sau máy tự nhớ, không hỏi lại.

## File trong repo

| File | Việc |
|---|---|
| `SIKE_HUB_with_key.lua` | Loader: hỏi key, kiểm tra qua server, rồi nạp hub |
| `Sike_Hub_Full.lua` | Thân hub **đã mã hoá** (payload RC4 + base64, 728 KB) |
| `keys.txt` | Đã vô hiệu — key do server quản lý |

⚠️ `Sike_Hub_Full.lua` bây giờ là **payload mã hoá**, không còn là Lua đọc được.
Đừng sửa tay, đừng beautify. Muốn đổi thân hub: sửa file gốc rồi mã hoá lại
(bảo tao, tao xuất bản mới) rồi commit đè lên đúng file này.

## Quản lý key

Key nằm trong database của server (Render + Supabase), không nằm trong repo:

- Lấy key miễn phí: https://sikekey-k7m2.web.zaka.live
- Trang admin (tạo / thu hồi / reset máy): https://sikekey-k7m2.web.zaka.live/admin.html
  → cần biến `ADMIN_KEY` trên Render

Mỗi key: hạn 48h, tự khoá vào máy đầu tiên dùng, revoke là chết ngay lần load sau.

## Lưu ý

- Không beautify / xuống dòng lại payload — mã hoá là hỏng ngay
- Đổi tên file trên GitHub thì phải sửa `CFG.HUB_URL` trong `SIKE_HUB_with_key.lua`
- Hub nằm cùng repo public nên **ai có link raw đều tải được file** — muốn chặn hẳn
  thì phải đưa hub sang server cấp qua API kèm key, không để trong repo
