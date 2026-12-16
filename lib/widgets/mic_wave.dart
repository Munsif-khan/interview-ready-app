import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../utils/constants.dart';

/// Big round microphone button. Pulses while [active] (recording).
class PulsingMic extends StatefulWidget {
  final bool active;
  final VoidCallback? onTap;
  final double size;
  final Color color;
  final IconData icon;

  const PulsingMic({
    super.key,
    required this.active,
    this.onTap,
    this.size = 80,
    this.color = AppColors.secondary,
    this.icon = Icons.mic,
  });

  @override
  State<PulsingMic> createState() => _PulsingMicState();
}

class _PulsingMicState extends State<PulsingMic> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));

  @override
  void initState() {
    super.initState();
    if (widget.active) _c.repeat();
  }

  @override
  void didUpdateWidget(covariant PulsingMic old) {
    super.didUpdateWidget(old);
    if (widget.active && !_c.isAnimating) {
      _c.repeat();
    } else if (!widget.active && _c.isAnimating) {
      _c.stop();
      _c.value = 0;
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final outer = widget.size * 1.7;
    return GestureDetector(
      onTap: widget.onTap,
      child: SizedBox(
        width: outer,
        height: outer,
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, child) {
            return Stack(
              alignment: Alignment.center,
              children: [
                if (widget.active)
                  for (final shift in [0.0, 0.5])
                    _ring(((_c.value + shift) % 1.0), outer),
                child!,
              ],
            );
          },
          child: Container(
            width: widget.size,
            height: widget.size,
            decoration: BoxDecoration(
              color: widget.color,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: widget.color.o(0.35),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Icon(
              widget.active ? Icons.stop : widget.icon,
              color: Colors.white,
              size: widget.size * 0.5,
            ),
          ),
        ),
      ),
    );
  }

  Widget _ring(double t, double outer) {
    final d = widget.size + (outer - widget.size) * t;
    return Container(
      width: d,
      height: d,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: widget.color.o(0.22 * (1 - t)),
      ),
    );
  }
}

/// Live audio waveform. [level] is 0..1 from the speech service.
class LiveWaveform extends StatefulWidget {
  final ValueListenable<double> level;
  final bool active;
  final Color color;
  final double height;

  const LiveWaveform({
    super.key,
    required this.level,
    required this.active,
    this.color = AppColors.secondary,
    this.height = 56,
  });

  @override
  State<LiveWaveform> createState() => _LiveWaveformState();
}

class _LiveWaveformState extends State<LiveWaveform> {
  static const int _count = 34;
  final List<double> _bars = List<double>.filled(_count, 0.05);
  final math.Random _rnd = math.Random();
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 70), (_) {
      if (!mounted) return;
      final target = widget.active ? 0.1 + widget.level.value * 0.9 : 0.04;
      final v = (target * (0.55 + 0.45 * _rnd.nextDouble())).clamp(0.04, 1.0);
      setState(() {
        _bars.removeAt(0);
        _bars.add(v);
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: widget.height,
      width: double.infinity,
      child: CustomPaint(painter: _WavePainter(List.of(_bars), widget.color)),
    );
  }
}

class _WavePainter extends CustomPainter {
  final List<double> bars;
  final Color color;
  _WavePainter(this.bars, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final gap = 4.0;
    final w = (size.width - gap * (bars.length - 1)) / bars.length;
    final paint = Paint()..color = color;
    for (int i = 0; i < bars.length; i++) {
      final h = (size.height * bars[i]).clamp(3.0, size.height);
      final x = i * (w + gap);
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, (size.height - h) / 2, w, h),
        Radius.circular(w / 2),
      );
      canvas.drawRRect(rect, paint..color = color.o(0.35 + 0.65 * bars[i]));
    }
  }

  @override
  bool shouldRepaint(covariant _WavePainter old) => true;
}

/// Animated speaker icon shown while the AI speaks.
class SpeakingIndicator extends StatefulWidget {
  final Color color;
  final double size;
  const SpeakingIndicator({super.key, this.color = AppColors.primary, this.size = 22});

  @override
  State<SpeakingIndicator> createState() => _SpeakingIndicatorState();
}

class _SpeakingIndicatorState extends State<SpeakingIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 900))
        ..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final icon = _c.value < 0.33
            ? Icons.volume_mute
            : (_c.value < 0.66 ? Icons.volume_down : Icons.volume_up);
        return Icon(icon, color: widget.color, size: widget.size);
      },
    );
  }
}
