<div align="center">
  <img src="assets/logo.png" alt="NassoMusic Logo" width="112" />
  <h1>NassoMusic</h1>
  <p><strong>Ứng dụng nghe nhạc trực tuyến &amp; ngoại tuyến từ YouTube — Không quảng cáo, lời bài hát đồng bộ thông minh và tự động cập nhật qua GitHub Releases.</strong></p>

  <p>
    <a href="https://github.com/NguyenSon26/NassoMusic/actions/workflows/ci.yml">
      <img src="https://github.com/NguyenSon26/NassoMusic/actions/workflows/ci.yml/badge.svg" alt="Flutter CI" />
    </a>
    <a href="https://github.com/NguyenSon26/NassoMusic/releases">
      <img src="https://img.shields.io/github/v/release/NguyenSon26/NassoMusic?label=Release&color=00B4D8" alt="Latest Release" />
    </a>
    <img src="https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white" alt="Flutter 3.x" />
    <img src="https://img.shields.io/badge/Platform-Android-3DDC84?logo=android&logoColor=white" alt="Android" />
  </p>
</div>

---

## Tính năng nổi bật

- **Phát nhạc không quảng cáo (Ad-Free YouTube Audio)**
  - Stream âm thanh gốc chất lượng cao từ YouTube thông qua `youtube_explode_dart` và `just_audio`, kèm `local_audio_proxy` giúp phát mượt mà, ổn định.
  - Phát nhạc nền (background playback) và điều khiển trực tiếp từ thanh thông báo / màn hình khóa (`audio_service`).
  - Lọc thông minh danh mục âm nhạc trên YouTube, loại bỏ livestream và nội dung không phải nhạc.

- **Lời bài hát đồng bộ thông minh (Synced Lyrics + Auto-Align)**
  - Lấy lời bài hát đa nguồn (LRCLIB, YouTube Captions, Genius) và hiển thị theo kiểu Spotify ngay bên dưới trình phát.
  - Tự động căn chỉnh (Auto-Align) thời gian lời bài hát khi thời lượng bản thu khác nhau, tự động cuộn và ghim lại đúng câu đang hát.

- **Nghe nhạc ngoại tuyến (Offline Mode)**
  - Tải bài hát về máy (`.m4a`), lưu kèm ảnh bìa và file lời bài hát (`.lrc`) để nghe bình thường ngay cả khi không có kết nối mạng.

- **Chế độ xem MV Video**
  - Tùy chọn bật/tắt chế độ xem MV đồng bộ trực tiếp trong trình phát và quản lý mặc định trong phần Cài đặt.

- **Gợi ý thông minh &amp; Thư viện cá nhân**
  - Phân tích lịch sử nghe gần đây để gợi ý bài hát và danh sách phát liên quan trên Trang chủ.
  - Hỗ trợ tìm kiếm thời gian thực, thêm bài hát vào Yêu thích hoặc nhiều Playlist tùy chọn, và dọn dẹp lịch sử nghe nhạc dễ dàng.

- **Tự động cập nhật trong ứng dụng (In-App Updater)**
  - Kiểm tra phiên bản mới từ **GitHub Releases**, tải trực tiếp file APK và mở trình cài đặt hệ thống mà không cần tìm link thủ công.

- **Giao diện hiện đại &amp; Cài đặt tiện lợi**
  - Thiết kế Dark Mode tối ưu, hỗ trợ Adaptive Launcher Icon, Android 12+ Splash Screen chuẩn tỷ lệ trên mọi kích thước màn hình, cùng tính năng xóa cache bộ nhớ tạm trong Cài đặt.

---

## Cấu trúc dự án

```text
NassoMusic/
├── .github/workflows/
│   ├── ci.yml                         # Tự động chạy flutter analyze & flutter test
│   └── release.yml                    # Tự động build APK & tạo GitHub Release khi push tag v*
├── assets/
│   └── logo.png                       # Logo chính thức của ứng dụng
├── lib/
│   ├── core/
│   │   ├── constants/                 # Hằng số ứng dụng, thể loại nhạc, cấu hình GitHub repo
│   │   ├── theme/                     # Bảng màu, gradient và theme Dark Mode
│   │   └── utils/                     # Tiện ích định dạng thời lượng
│   ├── models/                        # SongModel, PlaylistModel, GenreModel, LyricLine
│   ├── providers/                     # Quản lý state (AudioPlayer, Search, Library, Download, Settings)
│   ├── services/                      # YouTube, LocalAudioProxy, Lyrics, Download, Storage, Network, AppUpdate
│   ├── ui/
│   │   ├── screens/                   # Home, Search, Library, PlaylistDetail, FullPlayer, Lyrics, Settings
│   │   └── widgets/                   # SongCard, SongTile, RelatedSongs, HistoryCleanup, AppUpdateDialog, MV Player
│   └── main.dart                      # Điểm khởi chạy ứng dụng & khởi tạo AudioService
├── test/
│   └── models_and_services_test.dart  # Unit tests cho models, formatter & constants
└── pubspec.yaml
```

---

## Cài đặt &amp; Phát triển

### Yêu cầu môi trường
- Flutter SDK `>= 3.3.0 < 4.0.0`
- Dart SDK tương thích
- Android SDK / Android Studio (để build APK hoặc chạy máy ảo)

### Chạy dự án ở chế độ phát triển

```bash
git clone https://github.com/NguyenSon26/NassoMusic.git
cd NassoMusic
flutter pub get
flutter run
```

### Kiểm tra chất lượng mã nguồn &amp; Unit Test

```bash
flutter analyze
flutter test
```

### Build file APK phát hành (Release)

Để ký APK với keystore riêng:
1. Tạo file `android/key.properties` (không commit file này lên Git) với các khóa `storePassword`, `keyPassword`, `keyAlias`, `storeFile`.
2. Chạy lệnh build:

```bash
flutter build apk --release
```

File APK đầu ra nằm tại `build/app/outputs/flutter-apk/app-release.apk`.

---

## Quy trình phát hành phiên bản mới (GitHub Releases + In-App Update)

Ứng dụng sử dụng API của GitHub Releases để kiểm tra cập nhật. Khi bạn muốn phát hành bản mới (ví dụ `1.0.1`):

1. Cập nhật `version: 1.0.1+2` trong `pubspec.yaml` và commit lên nhánh `master`.
2. Tạo và đẩy tag phiên bản lên GitHub:

```bash
git tag -a v1.0.1 -m "Release v1.0.1"
git push origin v1.0.1
```

3. Workflow [`.github/workflows/release.yml`](.github/workflows/release.yml) sẽ tự động chạy `flutter analyze`, `flutter test`, build file `NassoMusic.apk` và đăng tải lên **GitHub Releases** để người dùng cập nhật trực tiếp trong app.

> **Lưu ý về chữ ký APK trên GitHub Actions**: Nếu muốn APK do GitHub Actions build dùng cùng chữ ký release với máy cá nhân, hãy thêm các GitHub Repository Secrets: `KEYSTORE_BASE64`, `KEY_ALIAS`, `KEY_PASSWORD`, `STORE_PASSWORD`.
