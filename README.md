# 🎵 NassoMusic - Ứng Dụng Nghe Nhạc Không Quảng Cáo

<p align="center">
  <img src="assets/images/logo.png" width="160" height="160" alt="NassoMusic Logo" style="border-radius: 24px; box-shadow: 0 8px 24px rgba(45, 104, 255, 0.4);" />
</p>

<p align="center">
  <b>Trải nghiệm nghe nhạc phong cách Spotify đỉnh cao, stream âm thanh trực tiếp từ YouTube, hoàn toàn KHÔNG QUẢNG CÁO.</b>
</p>

---

## ✨ Điểm Nổi Bật & Tính Năng

- 🚀 **Nguồn nhạc phong phú từ YouTube & Hoàn toàn Không Quảng Cáo**: Trích xuất luồng âm thanh nguyên bản (m4a/opus) trực tiếp từ YouTube, không dính quảng cáo xen giữa, không cần tài khoản YouTube Premium.
- 🎨 **Thiết kế Hiện Đại Mang Phong Cách Spotify**: 
  - Tông màu chủ đạo **Xanh dương - Trắng pha sắc Tím** hiện đại (Cyan `#00D2FF` -> Royal Blue `#2D68FF` -> Deep Violet `#7C3AED`).
  - Giao diện Dark Mode huyền ảo với hiệu ứng kính mờ (Frosted Glassmorphism).
- 🖼️ **Tích Hợp Biểu Tượng App Độc Quyền**: Biểu tượng ứng dụng NassoMusic vẽ nét phong cách anime đeo tai nghe đã được cấu hình hoàn chỉnh vào assets và toàn bộ hệ thống Launcher Icons của Android (`mipmap-mdpi`, `hdpi`, `xhdpi`, `xxhdpi`, `xxxhdpi`).
- 🎧 **Trình Phát Đỉnh Cao**:
  - **Mini Player**: Nổi phía trên thanh điều hướng, thao tác vuốt hoặc chạm mượt mà để mở Full Player.
  - **Full Player**: Bìa đĩa album lớn nổi bật, thanh tiến trình gradient tương tác, nút phát/tạm dừng gradient phát sáng, chế độ lặp (Off / All / One) và phát ngẫu nhiên (Shuffle).
  - **Hàng đợi phát (Queue)**: Xem danh sách bài hát kế tiếp, chạm để phát ngay, tự động tải bài gợi ý (Radio Mode) khi sắp hết bài.
- 🔍 **Tìm Kiếm Nhanh Chóng**:
  - Tìm kiếm tức thì bài hát, ca sĩ, album, MV.
  - Các thẻ thể loại màu sắc phong cách Spotify: V-Pop, Lo-Fi Chill, Pop US-UK, Anime & J-Pop, EDM, Acoustic, Rap Việt, Piano.
- 📚 **Thư Viện Cá Nhân**:
  - Lưu và quản lý danh sách **Bài hát đã thích** (Liked Songs).
  - Lịch sử nghe nhạc gần đây (Recently Played).
  - Tạo và quản lý Playlist tùy chỉnh của riêng bạn.
- 📲 **Hỗ Trợ Phát Nền (Background Playback)**: Tích hợp `audio_service` điều khiển phát nhạc tại màn hình khóa (Lockscreen) và thanh thông báo (Notification Tray) trên Android & iOS.
- 🍏 **Sẵn Sàng Mở Rộng Sang iOS**: Cấu hình đầy đủ `Info.plist` (Background Audio, Network Transport) để khi cần build lên iOS chỉ cần mở trên Xcode hoặc Mac.

---

## 🏗️ Cấu Trúc Dự Án (Clean Architecture)

```
NassoMusic/
├── assets/
│   └── images/
│       └── logo.png              # Logo ứng dụng 1000x1000
├── android/                      # Đã cấu hình Foreground Service, AudioService, Mipmap Icons
├── ios/                          # Đã cấu hình Background Audio & Transport Security
├── lib/
│   ├── main.dart                 # Điểm khởi động ứng dụng & cấu hình AudioService
│   ├── core/
│   │   ├── constants/            # AppConstants, thể loại nhạc & từ khóa tìm kiếm
│   │   ├── theme/                # AppColors, AppGradients, AppTheme (Xanh - Trắng - Tím)
│   │   └── utils/                # DurationFormatter...
│   ├── models/
│   │   ├── song_model.dart       # Model bài hát (tương thích MediaItem)
│   │   ├── playlist_model.dart   # Model danh sách phát cá nhân
│   │   └── genre_model.dart      # Model thể loại nhạc
│   ├── services/
│   │   ├── youtube_music_service.dart  # Bóc tách âm thanh YouTube & tìm kiếm không quảng cáo
│   │   ├── audio_player_handler.dart   # BaseAudioHandler điều khiển phát nền
│   │   └── storage_service.dart        # Lưu trữ bài hát yêu thích & playlist vào SharedPreferences
│   ├── providers/
│   │   ├── audio_player_provider.dart  # Quản lý trạng thái phát nhạc, thanh trượt, hàng đợi
│   │   ├── library_provider.dart       # Quản lý yêu thích & playlist
│   │   └── search_provider.dart        # Quản lý tìm kiếm
│   └── ui/
│       ├── screens/
│       │   ├── main_shell_screen.dart  # Khung sườn chính (BottomNav + Mini Player)
│       │   ├── home/home_screen.dart   # Màn hình chính (Chào hỏi, Trending, Quick Picks)
│       │   ├── search/search_screen.dart # Màn hình tìm kiếm & thẻ thể loại
│       │   ├── library/                # Màn hình thư viện & playlist chi tiết
│       │   └── player/                 # MiniPlayer, FullPlayer & QueueBottomSheet
│       └── widgets/                    # SongTile, SongCard, GradientButton, FrostedContainer...
└── pubspec.yaml
```

---

## 🚀 Hướng Dẫn Chạy Ứng Dụng

Flutter SDK đã được thiết lập sẵn sàng tại `D:\flutter`.

### 1. Kiểm tra thiết bị kết nối (Điện thoại Android hoặc Máy ảo):
```powershell
flutter devices
```

### 2. Chạy ứng dụng trên Android:
Bật chế độ **USB Debugging** (Gỡ lỗi USB) trên điện thoại Android của bạn, cắm cáp USB vào máy tính, sau đó chạy:
```powershell
flutter run
```

### 3. Build file cài đặt APK:
Để xuất file APK gửi sang điện thoại cài đặt trực tiếp:
```powershell
flutter build apk --release
```
File APK xuất ra sẽ nằm tại: `build/app/outputs/flutter-apk/app-release.apk`.

### 4. Mở rộng lên iOS:
Khi bạn có máy Mac:
```bash
flutter run -d ios
# hoặc build ipa:
flutter build ipa
```
Mọi cấu hình quyền phát nền `UIBackgroundModes` đã được chuẩn bị sẵn trong `ios/Runner/Info.plist`.
