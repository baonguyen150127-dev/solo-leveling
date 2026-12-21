# Solo Leveling — web đọ giờ học

App tĩnh một file `index.html`: tạo/vào phòng bằng mã, đấu trực tiếp 2 người
(thấy trạng thái + đồng hồ đối thủ, reaction, cam tùy chọn), hồ sơ thợ săn
cấp/XP/chuỗi ngày/thống kê môn tự sao lưu lên Supabase, bảng xếp hạng chung.
Mất mạng vẫn học được: hồ sơ giữ trên máy (localStorage + mã HS-…) và buổi
học tự gửi bù khi có mạng lại.

## 1. Chuẩn bị Supabase (làm 1 lần)

1. Tạo project miễn phí tại https://supabase.com (project hiện tại:
   `https://lvrakpztrglxgsclttgk.supabase.co`).
2. Vào **SQL Editor → New query**, dán toàn bộ file `schema.sql` kèm theo
   thư mục này, bấm **Run** (tạo 2 bảng `profiles`, `study_sessions` + RLS).
3. Vào **Authentication → Sign In / Providers**, bật
   **Allow anonymous sign-ins** để bạn bè vào chơi ngay, không cần đăng ký.
4. Vào **Project Settings → API Keys**, copy **Publishable key**
   (dạng `sb_publishable_...`).

## 2. Điền key vào web

Mở `index.html`, tìm khối **CẤU HÌNH SUPABASE** ở gần cuối file (ngay trước
thẻ script PeerJS) và thay dòng:

```js
const SUPABASE_PUBLISHABLE_KEY = 'ĐIỀN_KEY_VÀO_ĐÂY';
```

bằng Publishable key vừa copy. `SUPABASE_URL` đã điền sẵn project hiện tại,
đổi project thì sửa cả dòng URL.

> Chỉ điền **Publishable key** (key công khai, an toàn nhờ RLS).
> Tuyệt đối **không** điền secret key / service_role key / mật khẩu database
> vào file này — ai mở link cũng xem được mã nguồn trang.

Chưa điền key thì web vẫn chạy: đấu trực tiếp, cam, mã phòng/mã kết quả và
hồ sơ trên máy hoạt động bình thường, chỉ chưa sao lưu máy chủ và chưa có
bảng xếp hạng chung.

## 3. Host miễn phí (chọn 1 cách)

### Cách nhanh nhất: Netlify Drop
1. Vào https://app.netlify.com/drop
2. Kéo thả **cả thư mục `solo-leveling-web`** (hoặc file `index.html`) vào.
3. Netlify cho link HTTPS dạng `https://ten-ngau-nhien.netlify.app` —
   gửi link đó cho bạn bè. Muốn đổi tên: Site settings → Change site name.
   Cập nhật bản mới: kéo thả lại thư mục vào mục Deploys của site.

### GitHub Pages
1. Tạo repo public, đẩy `index.html` lên nhánh `main`.
2. Repo → Settings → Pages → Source: Deploy from a branch → `main` / root.
3. Link dạng `https://<username>.github.io/<repo>/`.

### Vercel
1. Vào https://vercel.com, Add New → Project, import repo GitHub chứa file,
   hoặc dùng Vercel CLI: `npx vercel deploy` trong thư mục này.
2. Framework Preset để **Other**, không cần build command.

## 4. Lưu ý quan trọng

- **Cam bắt buộc HTTPS.** Mở file trực tiếp trên máy (`file://`) hoặc host
  HTTP thường thì trình duyệt không cho bật cam. Cả 3 cách host trên đều có
  HTTPS sẵn. Lần đầu bật cam, trình duyệt sẽ hỏi quyền — bấm Cho phép.
- **Đăng nhập ẩn danh gắn với trình duyệt.** Hồ sơ tự lưu theo trình duyệt
  đang dùng; đổi máy/xóa dữ liệu trình duyệt thì thành thợ săn mới. Muốn
  giữ hồ sơ khi đổi máy: sao chép **mã hồ sơ HS-…** trong mục Hồ sơ thợ săn,
  sang máy mới dán vào rồi bấm Khôi phục (hồ sơ sẽ đồng bộ lên máy chủ).
- **Project Supabase free** không dùng khoảng 1 tuần sẽ tự tạm dừng; vào
  dashboard bấm khôi phục là dữ liệu còn nguyên.
- Bảng xếp hạng chung hiện 50 thợ săn XP cao nhất; tự cập nhật khi có
  người chốt giờ (Realtime) hoặc bấm **Tải lại bảng chung**.
- Đấu trực tiếp dùng WebRTC/PeerJS: hai máy nối thẳng với nhau, cam không
  qua máy chủ và không lưu lại. Mạng trường/công ty chặn WebRTC thì vẫn
  chơi bằng mã phòng + mã kết quả như cũ.
