import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../models/ticket.dart';

/// A ticket's picture. Links load straight from their own address (never with
/// our token); uploads are fetched through [bytes].
class AttachmentImage extends StatelessWidget {
  final Attachment attachment;
  final Future<Uint8List>? bytes;
  final BoxFit fit;

  const AttachmentImage({
    super.key,
    required this.attachment,
    this.bytes,
    this.fit = BoxFit.cover,
  });

  static Widget _broken() => const ColoredBox(
    color: AppColors.neutral400,
    child: Center(
      child: Icon(
        LucideIcons.imageOff,
        color: AppColors.neutral900,
        semanticLabel: 'Gambar nggak bisa dimuat',
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    if (attachment.isLink) {
      final uri = Uri.tryParse(attachment.url);
      if (uri == null || !(uri.isScheme('http') || uri.isScheme('https'))) {
        return _broken();
      }
      return Image.network(
        attachment.url,
        fit: fit,
        errorBuilder: (_, _, _) => _broken(),
      );
    }
    return FutureBuilder<Uint8List>(
      future: bytes,
      builder: (context, snapshot) {
        if (snapshot.hasError) return _broken();
        final data = snapshot.data;
        if (data == null) return const ColoredBox(color: AppColors.neutral400);
        return Image.memory(
          data,
          fit: fit,
          errorBuilder: (_, _, _) => _broken(),
        );
      },
    );
  }
}
