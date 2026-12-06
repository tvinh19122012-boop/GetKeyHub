# SIKE HUB — Key System (không cần HWID)

Script hub + server cấp key + trang web lấy key.

## Người chơi dùng thế nào

Dán 1 dòng vào executor:

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/tvinh19122012-boop/GetKeyHub/main/SIKE_HUB_with_key.lua"))()
```

Bảng key hiện ra → bấm **LẤY KEY** (nó copy link web) → mở link, bấm **Lấy key miễn phí**,
vượt link 1 bước → web trả key → copy dán vào script. Không phải nhập HWID ở đâu cả.

## Key hoạt động ra sao

- Key sống **48 giờ** (`KEY_TTL_HOURS`).
- Key cấp ra ở dạng **dùng cho mọi máy**, nhưng **tự khoá vào máy đầu tiên nhập key** (1 máy / key).
- Đổi máy: nhắn Telegram hỗ trợ kèm key để reset số máy.
- Mỗi IP lấy tối đa **6 key / ngày** (`AUTO_KEYS_PER_DAY`) để chặn spam.

## Cấu trúc repo

| Đường dẫn | Việc |
|---|---|
| `Sike_Hub_Full.lua` | Hub thật (UI + toàn bộ chức năng) |
| `SIKE_HUB_with_key.lua` | Loader khoá key — người chơi load file này |
| `keys.txt` | Danh sách key thủ công (chỉ dùng khi `API_BASE` để trống) |
| `server/server.js` | Key server (Express + Supabase) |
| `docs/` | Web lấy key (GitHub Pages) |
| `render.yaml` | Blueprint deploy server lên Render |

## Server — biến môi trường

| Biến | Ý nghĩa |
|---|---|
| `LINK4M_API` | API key của link4m để rút gọn link |
| `SITE_URL` | Địa chỉ trang web nhận key (không có `/` ở cuối) |
| `ADMIN_KEY` | Khoá vào trang admin |
| `KEY_TTL_HOURS` | Hạn key, mặc định 48 |
| `SUPABASE_URL` / `SUPABASE_KEY` | Lưu key vào Supabase (không có thì lưu file) |
| `AUTO_DEVICES` | Số máy tối đa cho key cấp tự động, mặc định 1 |
| `AUTO_KEYS_PER_DAY` | Số key tối đa mỗi IP mỗi ngày, mặc định 6 |

## API

| Endpoint | Việc |
|---|---|
| `GET /api/getlink?auto=1` | Tạo link4m, không cần HWID |
| `GET /api/getlink?hwid=...` | Cách cũ: link gắn HWID |
| `GET /api/redeem?token=...&auto=1` | Đổi token lấy key (không cần HWID) |
| `GET /api/verify?key=...` | Kiểm tra key còn hạn (không truyền `hwid` = chỉ check hạn) |
| `GET /api/verify?key=...&hwid=...` | Verify trong script, đồng thời khoá key vào máy lần đầu |
| `GET /api/admin/list?admin=...` | Danh sách key |
| `GET /api/admin/create` `/revoke` `/reset` | Tạo / xoá / reset số máy |

## Web

- Bản build đang nằm trong `docs/` (GitHub Pages: branch `main`, folder `/docs`).
- Bản đang chạy: `https://sikekey-k7m2.web.zaka.live`
- Sửa code: `pack/Sike_Key_Web/source` → `npm install && npm run build` → copy `dist/` vào `docs/`.
- Đổi địa chỉ server: `source/src/lib/api.ts` → `SERVER_URL`.
