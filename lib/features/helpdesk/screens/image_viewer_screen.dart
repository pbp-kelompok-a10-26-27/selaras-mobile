import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/motion.dart';
import '../models/ticket.dart';
import '../widgets/attachment_thumb.dart';

/// A ticket's pictures full screen: swipe or use the arrows, pinch to zoom.
class ImageViewerScreen extends StatefulWidget {
  final List<Attachment> attachments;
  final Future<Uint8List>? Function(Attachment) bytes;
  final int initial;

  const ImageViewerScreen({
    super.key,
    required this.attachments,
    required this.bytes,
    this.initial = 0,
  });

  @override
  State<ImageViewerScreen> createState() => _ImageViewerScreenState();
}

class _ImageViewerScreenState extends State<ImageViewerScreen> {
  late final _pages = PageController(initialPage: widget.initial);
  late int _index = widget.initial;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _go(int index) {
    if (reduceMotion(context)) {
      _pages.jumpToPage(index);
    } else {
      _pages.animateToPage(
        index,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    }
  }

  Future<void> _copy(String url) async {
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(ClipboardData(text: url));
    showToast(
      messenger,
      title: 'Tautan kesalin',
      message: 'Tempel di browser buat buka aslinya.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.attachments.length;
    final current = widget.attachments[_index];

    return Scaffold(
      backgroundColor: AppColors.secondary900,
      appBar: AppBar(
        backgroundColor: AppColors.secondary900,
        leading: IconButton(
          tooltip: 'Tutup',
          icon: const Icon(LucideIcons.x),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text('${_index + 1} / $count'),
        actions: [
          if (current.isLink)
            IconButton(
              tooltip: 'Salin tautan',
              icon: const Icon(LucideIcons.copy),
              onPressed: () => _copy(current.url),
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView.builder(
                controller: _pages,
                itemCount: count,
                onPageChanged: (index) => setState(() => _index = index),
                itemBuilder: (context, index) {
                  final item = widget.attachments[index];
                  return InteractiveViewer(
                    maxScale: 5,
                    child: SizedBox.expand(
                      child: AttachmentImage(
                        attachment: item,
                        bytes: widget.bytes(item),
                        fit: BoxFit.contain,
                      ),
                    ),
                  );
                },
              ),
            ),
            if (count > 1)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  IconButton(
                    tooltip: 'Gambar sebelumnya',
                    color: AppColors.neutral50,
                    disabledColor: AppColors.secondary500,
                    onPressed: _index == 0 ? null : () => _go(_index - 1),
                    icon: const Icon(LucideIcons.chevronLeft),
                  ),
                  IconButton(
                    tooltip: 'Gambar berikutnya',
                    color: AppColors.neutral50,
                    disabledColor: AppColors.secondary500,
                    onPressed: _index == count - 1
                        ? null
                        : () => _go(_index + 1),
                    icon: const Icon(LucideIcons.chevronRight),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
