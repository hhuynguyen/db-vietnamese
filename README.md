# BahnVN – tra cứu tàu & giao thông công cộng ở Đức cho người lớn tuổi

Ứng dụng phi thương mại, mã nguồn mở. Hai tab: **Tra Tàu** và **Vé Của Tôi** (lưu ảnh vé / mã QR ngay trên máy).

## Trải nghiệm & Tải về

- **Dùng trực tiếp trên web (không cần cài đặt):** [https://bahnvn.app](https://bahnvn.app)
- **Tải ứng dụng Android (APK):**
  - Trang phát hành (Releases): [https://github.com/hhuynguyen/db-vietnamese/releases/latest](https://github.com/hhuynguyen/db-vietnamese/releases/latest)
  - Tải nhanh bản APK mới nhất: [app-release.apk](https://github.com/hhuynguyen/db-vietnamese/releases/latest/download/app-release.apk)

App Flutter (ưu tiên Android & Web, sẵn sàng mở rộng iOS) 100% tiếng Việt, kèm thuật ngữ tiếng Đức để đối chiếu tại ga.
Dữ liệu lấy thẳng từ [Transitous](https://transitous.org); backend proxy Node.js nhỏ gọn là tùy chọn.

```
VietnameseDB/
├─ proxy/                      Backend proxy (Node.js ≥ 20, không cần thư viện ngoài)
│  ├─ src/transitous.js        Gọi Transitous: User-Agent `BahnVN/1.0.0 (link)`, chỉ api.transitous.org, đệm 60 giây
│  ├─ src/normalize.js         Chuẩn hóa: giờ dự kiến/thực tế, phút trễ, Gleis, Umstieg, chuyển tàu gấp < 5 phút
│  ├─ src/aliases.js           Gợi ý tên ga: "ga trung tâm Munich" -> "München Hbf", "Koeln" -> "Köln"
│  ├─ src/server.js            HTTP API + thông báo lỗi tiếng Việt
│  └─ test/                    Test (node --test) + dữ liệu Transitous thật
└─ app/                        App Flutter
   ├─ lib/data/transitous/     Gọi thẳng Transitous (mặc định): client, chuẩn hóa, giờ Đức, gợi ý tên ga
   ├─ lib/data/api/            ProxyApiClient – khi chạy qua proxy (PROXY_URL), lỗi tiếng Việt
   ├─ lib/data/repositories/   JourneyRepository (proxy) + DemoJourneyRepository (dữ liệu mẫu)
   ├─ lib/data/local/          Lưu cỡ chữ, ga quen thuộc, ga gần đây (shared_preferences)
   ├─ lib/data/tickets/        Lưu vé: danh sách + ảnh vé trong thư mục riêng của app
   ├─ lib/data/location/       Vị trí hiện tại làm ga đi (geolocator), lỗi quyền/GPS bằng tiếng Việt
   ├─ lib/core/app_info.dart   Tên app, phiên bản, User-Agent, link nguồn dữ liệu
   ├─ lib/domain/models/       Station, Journey, Leg, Transfer, TimePoint, TransitGroup, Ticket
   ├─ lib/domain/vi_text.dart  Câu chữ tiếng Việt + thuật ngữ Đức
   ├─ lib/state/               SettingsController, JourneySearchController, AlternativesController, TicketsController
   ├─ lib/ui/screens/          Khung 2 tab, tra cứu, chọn ga, chi tiết, lộ trình thay thế, vé, Thông tin ứng dụng
   ├─ lib/ui/widgets/          Thẻ chuyến, cảnh báo, nút A-/A+/A++, ô chọn ga…
   ├─ lib/ui/theme/            Màu tương phản cao, cỡ chữ gốc 18sp, vùng chạm 48–56dp
   └─ test/                    Test mô hình, độ tương phản, tràn chữ, ảnh chụp màn hình
```

Tầng `data` + `domain` + `state` không phụ thuộc Android; khi làm iOS chỉ cần `flutter create --platforms ios .`
(đã tạo sẵn thư mục `ios/`) và build trên máy Mac.

## 1. Cài đặt

| Thành phần | Phiên bản đã kiểm thử |
|---|---|
| Node.js | 22.14 |
| Flutter | 3.50.2 (Dart 3.14.2) |
| JDK cho Android | 21 (Eclipse Adoptium) |
| Android SDK | cmdline-tools + platform-tools; Gradle tự tải platform/build-tools khi build |

Nếu cài Flutter/Android SDK theo đường dẫn khác, sửa lại cho phù hợp:

```powershell
flutter config --jdk-dir="C:\Program Files\Eclipse Adoptium\jdk-21.0.6.7-hotspot" --android-sdk="D:\android-sdk"
```

Ghi chú Windows:
- sdkmanager bản mới dùng tên gói dạng `ndk/28.2.13676358`, `platforms/android-36`, `build-tools/36.0.0` (không còn dấu `;`).
  Gradle cần NDK này; nếu báo "sdkmanager did not install NDK", cài tay bằng tên gói mới.
- `android/gradle.properties` đã đặt `kotlin.incremental=false` để tránh lỗi
  "Could not close incremental caches" khi dự án và pub cache nằm ở hai ổ đĩa khác nhau.

## 2. Chạy backend proxy

```powershell
cd proxy
$env:TRANSITOUS_APP_URL = "https://github.com/hhuynguyen/db-vietnamese"   # link mã nguồn, gửi kèm User-Agent
npm start
```

Proxy chạy ở `http://localhost:8787`. Kiểm tra nhanh:

```powershell
curl "http://localhost:8787/api/stations?q=ga%20trung%20tam%20Koeln"
```

| Endpoint | Ý nghĩa |
|---|---|
| `GET /health` | Kiểm tra proxy |
| `GET /api/stations?q=` | Gợi ý ga (tối đa 8, chỉ ở Đức, bỏ trùng tên) |
| `GET /api/journeys?from=&to=` | Lộ trình. Thêm `fromLat/fromLon/toLat/toLon` (dự phòng khi mã ga đổi), `time` (ISO), `cursor` (chuyến muộn hơn), `fromName/toName` (tên hiển thị cho điểm tọa độ, ví dụ "Vị trí hiện tại"; không gửi tới Transitous) |

Biến môi trường: `PORT` (mặc định 8787), `HOST` (0.0.0.0), `TRANSITOUS_APP_URL`.
Proxy chỉ gọi `https://api.transitous.org/api/`, gửi `User-Agent: BahnVN/1.0.0 (link mã nguồn)`,
giới hạn 30 yêu cầu/phút mỗi IP và đệm kết quả (ga 6 giờ, lộ trình 60 giây) để không gây tải cho Transitous.
Tham số `modes=fast,regional,local` lọc loại tàu.

## 3. Chạy app Flutter (Android)

Mặc định app **gọi thẳng Transitous** (`lib/data/transitous/` là bản Dart của proxy: cùng User-Agent,
chỉ `api.transitous.org`, đệm 60 giây, gộp yêu cầu trùng, thử lại 1 lần). Không cần máy tính bật proxy,
dùng được cả Wi-Fi lẫn 4G.

```powershell
cd app
flutter pub get
flutter run                     # điện thoại/máy ảo Android, dữ liệu thật
flutter run -d chrome           # trình duyệt, dữ liệu thật
```

**Cài lên điện thoại Android** – build APK phát hành:

```powershell
flutter build apk --release --split-per-abi
```

Chép `build/app/outputs/flutter-apk/app-arm64-v8a-release.apk` (~19 MB, hợp với hầu hết điện thoại từ 2017)
sang điện thoại rồi mở để cài (cho phép "Cài ứng dụng không rõ nguồn gốc" khi được hỏi).
Bản `app-release.apk` (không có `--split-per-abi`) chạy trên mọi máy nhưng nặng ~53 MB.

**Đi qua proxy** (tùy chọn, ví dụ để gom bộ nhớ đệm cho nhiều người dùng):

```powershell
flutter run --dart-define=PROXY_URL=http://192.168.1.20:8787
```

**Không cần mạng – dữ liệu mẫu** (có đủ trạng thái: trễ, đổi đường ray, chuyển tàu gấp, hủy chuyến):

```powershell
flutter run --dart-define=DEMO=true
```

**Kiểm tra với Transitous thật** (gọi mạng, không nằm trong bộ test thường):

```powershell
$env:LIVE=1; flutter test test/live
```

Icon app (Android, iOS, web) tạo từ logo BahnVN, chỉ phần biểu tượng, không có chữ.

Bản debug cho phép HTTP thường (chỉ để thử với proxy trên máy tính). Nếu dùng proxy với bản phát hành,
hãy dùng HTTPS: `--dart-define=PROXY_URL=https://proxy-cua-ban.example`.

Xem nhanh trên trình duyệt (dùng để kiểm tra giao diện):

```powershell
flutter build web --dart-define=DEMO=true
python -m http.server 8080 --directory build/web
```

## 4. Kiểm thử từng bước

```powershell
cd proxy
npm test
```

17 test: User-Agent, khóa URL, đệm 60 giây, tính trễ/đổi ray/chuyển tàu gấp, hủy chuyến, dữ liệu Transitous thật, gợi ý tên ga tiếng Việt, lỗi mạng, dự phòng tọa độ.

```powershell
cd app
flutter analyze
flutter test
```

- `test/domain/` – đọc dữ liệu proxy, câu chữ tiếng Việt.
- `test/ui/contrast_test.dart` – mọi cặp chữ/nền quan trọng ≥ 7:1 (WCAG AAA), viền ô nhập ≥ 3:1.
- `test/ui/large_text_layout_test.dart` – cả luồng tra cứu → chi tiết → lộ trình thay thế ở A-, A+, A++ × cỡ chữ hệ thống
  100%/130% × màn hình 360dp và 412dp; test hỏng nếu có chữ bị tràn.
- `test/ui/tickets_test.dart` – hạn vé, thêm/xóa vé, thanh điều hướng, màn hình Thông tin.
- `test/visual/` – ảnh chụp màn hình (tra cứu, kết quả, chi tiết, vé, thông tin) với font Roboto thật ở 3 cỡ chữ (`test/visual/goldens/*.png`).
  Cập nhật ảnh sau khi đổi giao diện có chủ đích: `flutter test test/visual --update-goldens`.

Khi đổi `proxy/src/normalize.js`, tạo lại dữ liệu mẫu cho app:

```powershell
cd proxy
npm run fixture
Copy-Item ..\app\test\fixtures\journeys.json ..\app\assets\demo\journeys.json
```

Kiểm thử thủ công trên điện thoại (nên làm ngoài trời):
1. Bấm A++ → thoát app → mở lại: cỡ chữ vẫn là A++.
2. Gõ "ga trung tam Koeln" → thấy "Köln Hbf".
3. Chọn nhanh ga đi → Đổi chiều → hai ga đổi chỗ.
4. Chọn Ngày Giờ → chọn ngày trên lịch → chọn giờ → ô hiện ngày giờ đã chọn.
5. Vé Của Tôi → Thêm Vé Mới → Chụp ảnh vé → LƯU VÉ → Mở Sáng Màn Hình: màn hình sáng tối đa, thoát ra trở lại như cũ.
6. Nút (i) trên thanh tiêu đề → Thông tin ứng dụng → bấm link transitous.org/sources mở trình duyệt.
7. Tắt mạng → TÌM CHUYẾN TÀU → thấy thông báo tiếng Việt và nút "Thử lại".
8. Chế độ DEMO: thẻ đầu có "Trễ 12 phút (Verspätung)", "Đổi đường ray: 7 thay vì 4 (Gleiswechsel)",
   khung vàng "Chuyển tàu gấp…" và nút "Tìm lộ trình thay thế"; thẻ thứ hai là "Hủy chuyến (Zugausfall)".

## 5. Thiết kế cho người lớn tuổi

- Chữ gốc 18sp (giờ tàu 34sp); A-/A+/A++ = ×1,0 / ×1,25 / ×1,5, nhân với cỡ chữ hệ thống, tối đa ×2,2.
- Nút chính cao 56–64dp, nút phụ ≥ 48dp, khoảng cách ≥ 12dp. Không có thao tác vuốt ẩn; mọi thứ là nút có chữ.
- Trạng thái luôn có biểu tượng + chữ, không chỉ dựa vào màu: xanh lá đậm = đúng giờ, đỏ đậm = trễ/hủy,
  nâu cam = đổi đường ray, khung vàng viền cam = chuyển tàu gấp.
- Khi chữ lớn: tên ga dài xuống dòng (không cắt "…"), hai nút trên thẻ xếp dọc, biểu tượng phóng theo chữ.
- Font hệ thống (Roboto trên Android) vì hỗ trợ đầy đủ dấu tiếng Việt và ký tự ä/ö/ü/ß.
- Bản web bật sẵn cây semantics để trình đọc màn hình đọc được nhãn tiếng Việt.
- Nút "Dùng vị trí hiện tại" ngay dưới ô Ga đi: chỉ hỏi quyền vị trí khi bấm. Tọa độ làm tròn ~10 m,
  không lưu vào ga quen thuộc/gần đây. Lộ trình bắt đầu bằng đoạn đi bộ tới ga gần nhất.
  GPS tắt / bị từ chối quyền / ở ngoài nước Đức đều có thông báo tiếng Việt và nút mở Cài đặt.

## 6. Nguồn dữ liệu & miễn trừ trách nhiệm

Dữ liệu giao thông: Transitous (transitous.org), tổng hợp từ dữ liệu mở của các hãng vận tải và DELFI;
địa danh © OpenStreetMap contributors. App hiển thị nguồn và lời miễn trừ ở cuối mỗi danh sách kết quả:
giờ tàu, đường ray và tình trạng trễ có thể thay đổi bất cứ lúc nào – luôn kiểm tra lại bảng điện tử và loa thông báo tại ga.

Màn hình **Thông tin ứng dụng** (nút (i) trên thanh tiêu đề) ghi rõ: app phi thương mại, mã nguồn mở; link
https://transitous.org/sources/; "Dữ liệu bản đồ & đường đi bộ © OpenStreetMap contributors"; và lời miễn trừ trách nhiệm.

Transitous là dịch vụ cộng đồng miễn phí: hãy giữ lượng truy vấn thấp, đặt `TRANSITOUS_APP_URL`
và đọc điều khoản sử dụng tại transitous.org trước khi phát hành rộng rãi.
