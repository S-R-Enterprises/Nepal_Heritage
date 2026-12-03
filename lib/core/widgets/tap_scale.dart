import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

/// A small press animation for tappable surfaces.
///
/// [TapScale] listens to raw pointer events instead of owning the tap gesture,
/// so it can wrap an existing [InkWell], button, or `GestureDetector` without
/// stealing its gesture. Give [onTap] only when the child is not already
/// tappable.
class TapScale extends StatefulWidget {
  const TapScale({
    super.key,
    required this.child,
    this.onTap,
    this.scale = 0.96,
    this.pressDuration = const Duration(milliseconds: 100),
    this.releaseDuration = const Duration(milliseconds: 180),
    this.enabled = true,
    this.behavior = HitTestBehavior.opaque,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double scale;
  final Duration pressDuration;
  final Duration releaseDuration;
  final bool enabled;
  final HitTestBehavior behavior;

  @override
  State<TapScale> createState() => _TapScaleState();
}

class _TapScaleState extends State<TapScale> {
  bool _pressed = false;
  bool _cancelledByDrag = false;
  int _activePointers = 0;
  Offset? _downPosition;

  void _handleDown(PointerDownEvent event) {
    if (!widget.enabled) return;
    _activePointers++;
    _downPosition ??= event.position;
    _cancelledByDrag = false;
    if (_pressed) return;
    setState(() => _pressed = true);
  }

  void _handleMove(PointerMoveEvent event) {
    if (!widget.enabled || _cancelledByDrag) return;
    final origin = _downPosition;
    if (origin == null) return;
    // A scroll should not leave the card shrunk: cancel the press as soon as
    // the finger travels beyond the normal tap slop.
    if ((event.position - origin).distance > kTouchSlop) {
      _cancelledByDrag = true;
      if (_pressed) setState(() => _pressed = false);
    }
  }

  void _handleUp(PointerEvent event) {
    if (!widget.enabled) return;
    _releasePointer();
  }

  void _handleCancel(PointerCancelEvent event) {
    if (!widget.enabled) return;
    _releasePointer();
  }

  void _releasePointer() {
    if (_activePointers > 0) _activePointers--;
    if (_activePointers == 0) {
      _downPosition = null;
      _cancelledByDrag = false;
    }
    if (!_pressed) return;
    setState(() => _pressed = false);
  }

  @override
  void didUpdateWidget(TapScale oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enabled && _pressed) {
      _pressed = false;
      _activePointers = 0;
      _downPosition = null;
      _cancelledByDrag = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    final duration = _pressed ? widget.pressDuration : widget.releaseDuration;

    Widget child = AnimatedScale(
      scale: _pressed ? widget.scale : 1,
      duration: reduceMotion ? Duration.zero : duration,
      curve: _pressed ? Curves.easeOut : Curves.easeOutCubic,
      alignment: Alignment.center,
      child: widget.child,
    );

    child = Listener(
      behavior: widget.behavior,
      onPointerDown: _handleDown,
      onPointerMove: _handleMove,
      onPointerUp: _handleUp,
      onPointerCancel: _handleCancel,
      child: child,
    );

    if (widget.onTap != null && widget.enabled) {
      child = GestureDetector(
        behavior: widget.behavior,
        onTap: widget.onTap,
        child: child,
      );
    }

    return child;
  }
}
