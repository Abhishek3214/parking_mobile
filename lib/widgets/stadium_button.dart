import 'package:flutter/material.dart';
import '../stadium_theme.dart';

class StadiumButton extends StatefulWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isSecondary;
  final bool isLoading;
  final Gradient? customGradient;

  const StadiumButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.isSecondary = false,
    this.isLoading = false,
    this.customGradient,
  });

  @override
  State<StadiumButton> createState() => _StadiumButtonState();
}

class _StadiumButtonState extends State<StadiumButton> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.96).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeIn),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleTapDown(TapDownDetails details) {
    if (widget.onPressed != null && !widget.isLoading) {
      _controller.forward();
    }
  }

  void _handleTapUp(TapUpDetails details) {
    if (widget.onPressed != null && !widget.isLoading) {
      _controller.reverse();
    }
  }

  void _handleTapCancel() {
    if (widget.onPressed != null && !widget.isLoading) {
      _controller.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDisabled = widget.onPressed == null || widget.isLoading;

    // Background decoration
    Decoration buttonDecoration;
    TextStyle textStyle;

    if (isDisabled) {
      buttonDecoration = BoxDecoration(
        color: Colors.black.withOpacity(0.05),
        borderRadius: StadiumTheme.buttonRadius,
      );
      textStyle = StadiumTheme.bodyBold(context, 
        color: Colors.black.withOpacity(0.3)
      );
    } else if (widget.isSecondary) {
      buttonDecoration = BoxDecoration(
        color: StadiumTheme.lightCard,
        borderRadius: StadiumTheme.buttonRadius,
        border: Border.all(
          color: StadiumTheme.lightBorder,
          width: 1.5,
        ),
        boxShadow: StadiumTheme.softShadow(context),
      );
      textStyle = StadiumTheme.bodyBold(context, 
        color: StadiumTheme.lightTextPrimary
      );
    } else {
      buttonDecoration = BoxDecoration(
        gradient: widget.customGradient ?? StadiumTheme.sportGradient,
        borderRadius: StadiumTheme.buttonRadius,
        boxShadow: [
          BoxShadow(
            color: StadiumTheme.primaryGreen.withOpacity(0.3),
            blurRadius: 12,
            offset: const Offset(0, 6),
          )
        ],
      );
      textStyle = StadiumTheme.bodyBold(context, color: Colors.white);
    }

    return GestureDetector(
      onTapDown: _handleTapDown,
      onTapUp: _handleTapUp,
      onTapCancel: _handleTapCancel,
      onTap: widget.isLoading ? null : widget.onPressed,
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: Container(
          height: 56,
          decoration: buttonDecoration,
          padding: const EdgeInsets.symmetric(horizontal: 24),
          alignment: Alignment.center,
          child: widget.isLoading
              ? const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (widget.icon != null) ...[
                      Icon(
                        widget.icon,
                        color: textStyle.color,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                    ],
                    Text(
                      widget.label,
                      style: textStyle,
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
