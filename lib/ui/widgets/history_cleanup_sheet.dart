import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../providers/library_provider.dart';

class HistoryCleanupSheet {
  static Future<void> show(BuildContext context) async {
    final library = context.read<LibraryProvider>();
    final total = library.historySongs.length;
    if (total == 0) return;

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surfaceElevated,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Dọn dẹp lịch sử nghe nhạc',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Hiện có $total bài hát trong lịch sử (tối đa 100 bài)',
                style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
              ),
              const Divider(color: Colors.white10, height: 24),
              if (total > 6)
                ListTile(
                  leading: const Icon(Icons.cleaning_services_rounded, color: AppColors.brightCyan),
                  title: const Text('Chỉ giữ 6 bài gần nhất', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)),
                  subtitle: Text('Xóa ${total - 6} bài cũ hơn (chỉ giữ lưới Trang chủ)', style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
                  onTap: () async {
                    Navigator.pop(ctx);
                    await library.trimHistory(keepCount: 6);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Đã dọn bớt, chỉ giữ lại 6 bài gần nhất')),
                      );
                    }
                  },
                ),
              if (total > 15)
                ListTile(
                  leading: const Icon(Icons.auto_fix_high_rounded, color: AppColors.accentPurple),
                  title: const Text('Chỉ giữ 15 bài gần nhất', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)),
                  subtitle: Text('Xóa ${total - 15} bài nghe quá lâu', style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
                  onTap: () async {
                    Navigator.pop(ctx);
                    await library.trimHistory(keepCount: 15);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Đã dọn bớt, chỉ giữ lại 15 bài gần nhất')),
                      );
                    }
                  },
                ),
              ListTile(
                leading: const Icon(Icons.delete_sweep_rounded, color: Colors.redAccent),
                title: const Text('Xóa toàn bộ lịch sử nghe', style: TextStyle(color: Colors.redAccent, fontSize: 14, fontWeight: FontWeight.w600)),
                subtitle: const Text('Làm trống hoàn toàn mục Nghe gần đây & Lịch sử', style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
                onTap: () async {
                  Navigator.pop(ctx);
                  await library.clearHistory();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Đã xóa toàn bộ lịch sử nghe nhạc')),
                    );
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
