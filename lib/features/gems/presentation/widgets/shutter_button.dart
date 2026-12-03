import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

class ShutterButton extends StatelessWidget {
  const ShutterButton({
    super.key,
    required this.enabled,
    required this.onTap,
    this.busy = false,
  });

  final bool enabled;
  final bool busy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final canTap = enabled && !busy;
    return Semantics(
      button: true,
      enabled: canTap,
      child: GestureDetector(
        onTap: canTap ? onTap : null,
        child: Container(
          width: 84,
          height: 84,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: canTap
                ? AppColors.goldBright
                : AppColors.muted.withValues(alpha: 0.5),
            border: Border.all(
              color: AppColors.white.withValues(alpha: 0.8),
              width: 4,
            ),
          ),
          child: busy
              ? const Center(
                  child: SizedBox(
                    width: 28,
                    height: 28,
                    child: CircularProgressIndicator(
                      strokeWidth: 3,
                      color: AppColors.onGold,
                    ),
                  ),
                )
              : Icon(
                  Icons.camera_alt,
                  size: 34,
                  color: canTap ? AppColors.onGold : AppColors.surfaceDeep,
                ),
        ),
      ),
    );
  }
}
