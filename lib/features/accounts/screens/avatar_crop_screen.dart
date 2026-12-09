import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/breakpoints.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/feedback.dart';
import '../data/auth_api.dart';
import '../utils/avatar_crop.dart';

/// Lets the user drag and pinch the photo inside a circle before it is used.
/// Pops `true` once [onUse] has succeeded.
class AvatarCropScreen extends StatefulWidget {
  final Uint8List photo;
  final Future<void> Function(Uint8List png) onUse;

  const AvatarCropScreen({super.key, required this.photo, required this.onUse});

  @override
  State<AvatarCropScreen> createState() => _AvatarCropScreenState();
}

class _AvatarCropScreenState extends State<AvatarCropScreen> {
  static const double _maxZoom = 4;

  final _transform = TransformationController();
  ui.Size? _image;
  double _viewport = 0;
  bool _unreadable = false;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _measure();
  }

  Future<void> _measure() async {
    try {
      final codec = await ui.instantiateImageCodec(widget.photo);
      final image = (await codec.getNextFrame()).image;
      final size = ui.Size(image.width.toDouble(), image.height.toDouble());
      image.dispose();
      codec.dispose();
      if (mounted) setState(() => _image = size);
    } on Exception {
      if (mounted) setState(() => _unreadable = true);
    }
  }

  @override
  void dispose() {
    _transform.dispose();
    super.dispose();
  }

  /// The photo's size on screen before any zoom: it just covers the square.
  ui.Size get _covered {
    final image = _image!;
    return image * (_viewport / math.min(image.width, image.height));
  }

  double get _zoom => _transform.value.getMaxScaleOnAxis().clamp(1.0, _maxZoom);

  /// Centres the photo the first time the viewport size is known.
  void _fit(double viewport) {
    if (_viewport == viewport) return;
    _viewport = viewport;
    // This runs during layout, and the zoom slider listens to the transform
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _transform.value = _centred();
    });
  }

  Matrix4 _centred() => Matrix4.translationValues(
    (_viewport - _covered.width) / 2,
    (_viewport - _covered.height) / 2,
    0,
  );

  /// Zooms around the middle of the circle and moves by [shift], never letting
  /// an edge of the photo into the square.
  void _place({double? zoom, Offset shift = Offset.zero}) {
    final from = _zoom;
    final to = (zoom ?? from).clamp(1.0, _maxZoom);
    final current = _transform.value.getTranslation();
    final middle = _viewport / 2;
    double axis(double at, double length, double move) =>
        (middle - (middle - at) / from * to + move).clamp(
          _viewport - length * to,
          0.0,
        );

    _transform.value = Matrix4.diagonal3Values(to, to, 1)
      ..setTranslationRaw(
        axis(current.x, _covered.width, shift.dx),
        axis(current.y, _covered.height, shift.dy),
        0,
      );
  }

  Future<void> _use() async {
    final navigator = Navigator.of(context);
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final matrix = _transform.value;
      final shift = matrix.getTranslation();
      await widget.onUse(
        await cropToPng(
          widget.photo,
          visibleSquare(
            image: _image!,
            viewport: _viewport,
            scale: matrix.getMaxScaleOnAxis(),
            translation: Offset(shift.x, shift.y),
          ),
        ),
      );
      navigator.pop(true);
    } on AuthException catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = error.fieldErrors['avatar'] ?? error.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Atur fotomu'),
        backgroundColor: AppColors.secondary700,
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final stage = ColoredBox(
              color: AppColors.secondary900,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Center(
                  child: _unreadable
                      ? const Text(
                          'Fotonya nggak bisa dibaca. Pilih yang lain.',
                          style: TextStyle(color: AppColors.neutral50),
                        )
                      : _image == null
                      ? const CircularProgressIndicator(
                          color: AppColors.primary300,
                        )
                      : _stage(),
                ),
              ),
            );
            // Side by side when the phone is held sideways
            return Breakpoints.isWide(constraints.maxWidth)
                ? Row(
                    children: [
                      Expanded(child: SizedBox.expand(child: stage)),
                      SizedBox(
                        width: 340,
                        child: Center(
                          child: SingleChildScrollView(child: _controls()),
                        ),
                      ),
                    ],
                  )
                : Column(
                    children: [
                      Expanded(child: SizedBox.expand(child: stage)),
                      _controls(),
                    ],
                  );
          },
        ),
      ),
    );
  }

  /// Everything the gestures do is also available here as buttons.
  Widget _controls() {
    final ready = _image != null && !_saving;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FormBanner(message: _error),
          const Text(
            'Geser dan cubit buat ngepasin.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.neutral900),
          ),
          ValueListenableBuilder<Matrix4>(
            valueListenable: _transform,
            builder: (context, _, _) => Row(
              children: [
                IconButton(
                  tooltip: 'Perkecil',
                  onPressed: ready ? () => _place(zoom: _zoom - 0.25) : null,
                  icon: const Icon(LucideIcons.zoomOut),
                ),
                Expanded(
                  child: Slider(
                    value: _zoom,
                    min: 1,
                    max: _maxZoom,
                    activeColor: AppColors.secondary600,
                    semanticFormatterCallback: (value) =>
                        'Zoom ${value.toStringAsFixed(1)} kali',
                    onChanged: ready ? (value) => _place(zoom: value) : null,
                  ),
                ),
                IconButton(
                  tooltip: 'Perbesar',
                  onPressed: ready ? () => _place(zoom: _zoom + 0.25) : null,
                  icon: const Icon(LucideIcons.zoomIn),
                ),
                IconButton(
                  tooltip: 'Atur ulang',
                  onPressed: ready ? () => _transform.value = _centred() : null,
                  icon: const Icon(LucideIcons.rotateCcw),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          AppButton(
            label: 'Pakai foto ini',
            loading: _saving,
            onPressed: _image == null ? null : _use,
          ),
          const SizedBox(height: 10),
          AppButton(
            label: 'Batal',
            variant: AppButtonVariant.outline,
            onPressed: _saving ? null : () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }

  Widget _stage() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final side = math.min(constraints.biggest.shortestSide, 360.0);
        _fit(side);
        // Screen reader users move the photo with these actions
        return Semantics(
          customSemanticsActions: {
            for (final (label, shift) in const [
              ('Geser kiri', Offset(-24, 0)),
              ('Geser kanan', Offset(24, 0)),
              ('Geser atas', Offset(0, -24)),
              ('Geser bawah', Offset(0, 24)),
            ])
              CustomSemanticsAction(label: label): () => _place(shift: shift),
          },
          child: SizedBox.square(
            dimension: side,
            child: Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: InteractiveViewer(
                    transformationController: _transform,
                    constrained: false,
                    minScale: 1,
                    maxScale: _maxZoom,
                    child: Image.memory(
                      widget.photo,
                      width: _covered.width,
                      height: _covered.height,
                      fit: BoxFit.fill,
                      semanticLabel: 'Foto yang dipilih',
                    ),
                  ),
                ),
                // The circle shows what other people will see
                IgnorePointer(
                  child: Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.neutral50, width: 3),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
