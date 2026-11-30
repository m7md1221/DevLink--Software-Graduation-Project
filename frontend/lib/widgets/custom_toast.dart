import 'package:flutter/material.dart';
import '../theme/dl_context.dart';
import '../theme/devlink_tokens.dart';

class CustomToast {
  static void show(BuildContext context, String message, {bool isError = false}) {
    OverlayState? overlay = Overlay.of(context);
    OverlayEntry overlayEntry;

    overlayEntry = OverlayEntry(
      builder: (context) => _ToastWidget(
        message: message,
        isError: isError,
      ),
    );

    overlay.insert(overlayEntry);

    Future.delayed(const Duration(seconds: 3), () {
      if (overlayEntry.mounted) {
        overlayEntry.remove();
      }
    });
  }
}

class _ToastWidget extends StatefulWidget {
  final String message;
  final bool isError;

  const _ToastWidget({required this.message, this.isError = false});

  @override
  State<_ToastWidget> createState() => _ToastWidgetState();
}

class _ToastWidgetState extends State<_ToastWidget> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(1.5, 0), // يبدأ من برا الشاشة (اليمين)
      end: const Offset(0, 0),    // ينزل للنص
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );

    _controller.forward();

    // يختفي بعد 3 ثواني
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) {
        _controller.reverse();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    // الألوان بناءً على الحالة
    final bgColor = context.cs.surfaceContainerLowest;
    final textColor = context.cs.onSurface;
    final borderColor = widget.isError ? context.cs.error : context.dl.success;
    final icon = widget.isError ? Icons.error_outline_rounded : Icons.check_circle_rounded;

    return PositionedDirectional(
      top: 40,
      end: 20,
      child: SlideTransition(
        position: _slideAnimation,
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: Material(
            color: Colors.transparent,
            child: Container(
              width: 300,
              padding: const EdgeInsets.symmetric(horizontal: DevLinkTokens.spaceLg, vertical: DevLinkTokens.spaceMd),
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                border: Border.all(color: borderColor.withOpacity(0.5), width: 1.5),
                
              ),
              child: Row(
                children: [
                  Icon(icon, color: borderColor, size: DevLinkTokens.iconLg),
                  const SizedBox(width: DevLinkTokens.spaceMd),
                  Expanded(
                    child: Text(
                      widget.message,
                      style: TextStyle(
                        color: textColor,
                        fontSize: DevLinkTokens.fontLabel,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}