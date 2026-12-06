import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';

/// Reusable Mockup Widgets strictly adhering to DESIGN.md and vi_dien_tu_mockup_canvas.html
/// Classes: .hd, .cd, .hero, .bt, .b2, .in, .rw, .ic, .mu, .pl, .ch, .bar, .sh

/// Standard Header (.hd): Back icon + Title (13px, weight 500) + Action icon
class MockupHeader extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final VoidCallback? onBack;
  final Widget? rightAction;
  final IconData? leftIcon;

  const MockupHeader({
    super.key,
    required this.title,
    this.onBack,
    this.rightAction,
    this.leftIcon = Icons.arrow_back,
  });

  @override
  Size get preferredSize => const Size.fromHeight(48);

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      color: AppTheme.surface2,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          if (leftIcon != null)
            Tooltip(
              message: 'Quay lại',
              child: Semantics(
                label: 'Quay lại',
                button: true,
                child: InkWell(
                  onTap: onBack ?? () => Navigator.of(context).maybePop(),
                  borderRadius: BorderRadius.circular(22),
                  child: SizedBox(
                    width: 44,
                    height: 44,
                    child: Icon(leftIcon, size: 21, color: AppTheme.textSecondary),
                  ),
                ),
              ),
            )
          else
            const SizedBox(width: 44),
          Expanded(
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (rightAction != null)
            rightAction!
          else
            const SizedBox(width: 44),
        ],
      ),
    );
  }
}

/// Standard Card (.cd): background surface1, radius 10px, padding 10px 12px, border 0.5px
class MockupCard extends StatelessWidget {
  final Widget child;
  final bool isSelected;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;

  const MockupCard({
    super.key,
    required this.child,
    this.isSelected = false,
    this.onTap,
    this.padding = const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
  });

  @override
  Widget build(BuildContext context) {
    final borderCol = isSelected ? AppTheme.fillAccent : AppTheme.border;
    final borderWidth = isSelected ? 1.5 : 0.5;

    final content = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: AppTheme.surface1,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderCol, width: borderWidth),
      ),
      child: child,
    );

    if (onTap != null) {
      return InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: content,
      );
    }
    return content;
  }
}

/// Hero Banner Card (.hero): background fillAccent, onAccent text, radius 12px, padding 10-12px
class MockupHeroCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const MockupHeroCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: AppTheme.fillAccent,
        borderRadius: BorderRadius.circular(12),
      ),
      child: DefaultTextStyle(
        style: const TextStyle(color: AppTheme.onAccent, fontFamily: 'Roboto'),
        child: child,
      ),
    );
  }
}

/// Primary Button (.bt): fillAccent background, onAccent text, radius 8px, padding 8px
class MockupPrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final IconData? icon;

  const MockupPrimaryButton({
    super.key,
    required this.label,
    this.onPressed,
    this.isLoading = false,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: isLoading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppTheme.fillAccent,
          foregroundColor: AppTheme.onAccent,
          elevation: 0,
          minimumSize: const Size(double.infinity, 46),
          padding: const EdgeInsets.symmetric(vertical: 11),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          textStyle: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
        ),
        child: isLoading
            ? const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 17, color: Colors.white),
                    const SizedBox(width: 6),
                  ],
                  Text(label),
                ],
              ),
      ),
    );
  }
}

/// Secondary Button (.b2): borderStrong, radius 8px
class MockupSecondaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  const MockupSecondaryButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: AppTheme.textPrimary,
          minimumSize: const Size(double.infinity, 44),
          padding: const EdgeInsets.symmetric(vertical: 10),
          side: const BorderSide(color: AppTheme.borderStrong, width: 0.5),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          textStyle: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 16, color: AppTheme.textSecondary),
              const SizedBox(width: 5),
            ],
            Text(label),
          ],
        ),
      ),
    );
  }
}

/// Status Pill Badge (.pl): ok, wn, er styles
enum MockupPillType { ok, wn, er, accent }

class MockupStatusPill extends StatelessWidget {
  final String text;
  final MockupPillType type;

  const MockupStatusPill({
    super.key,
    required this.text,
    this.type = MockupPillType.ok,
  });

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color fg;

    switch (type) {
      case MockupPillType.ok:
        bg = AppTheme.bgSuccess;
        fg = AppTheme.textSuccess;
        break;
      case MockupPillType.wn:
        bg = AppTheme.bgWarning;
        fg = AppTheme.textWarning;
        break;
      case MockupPillType.er:
        bg = AppTheme.bgDanger;
        fg = AppTheme.textDanger;
        break;
      case MockupPillType.accent:
        bg = AppTheme.bgAccent;
        fg = AppTheme.textAccent;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w500,
          color: fg,
        ),
      ),
    );
  }
}

/// List Row (.rw): Icon in circular .ic (26px), title + subtitle, right value
class MockupListRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  const MockupListRow({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10.0),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: const BoxDecoration(
                color: AppTheme.bgAccent,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 17, color: AppTheme.textAccent),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: AppTheme.textPrimary,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
            if (trailing != null) trailing!,
          ],
        ),
      ),
    );

    if (onTap != null) {
      return InkWell(
        onTap: onTap,
        child: Container(
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: AppTheme.border, width: 0.5)),
          ),
          child: row,
        ),
      );
    }

    return Container(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppTheme.border, width: 0.5)),
      ),
      child: row,
    );
  }
}

/// Progress Bar (.bar): height 6px, radius 3px, border background, fillAccent indicator
class MockupProgressBar extends StatelessWidget {
  final double progress; // 0.0 to 1.0
  final Color? color;

  const MockupProgressBar({
    super.key,
    required this.progress,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final clamped = progress.clamp(0.0, 1.0);
    return Container(
      height: 6,
      decoration: BoxDecoration(
        color: AppTheme.borderStrong.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(3),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          return Align(
            alignment: Alignment.centerLeft,
            child: Container(
              width: constraints.maxWidth * clamped,
              height: 6,
              decoration: BoxDecoration(
                color: color ?? AppTheme.fillAccent,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Chip Option (.ch, .sel): radius 999px, selected fillAccent
class MockupChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const MockupChip({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 36),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isSelected ? AppTheme.fillAccent : Colors.transparent,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: isSelected ? Colors.transparent : AppTheme.borderStrong,
                width: 0.5,
              ),
            ),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: isSelected ? FontWeight.w500 : FontWeight.normal,
                color: isSelected ? AppTheme.onAccent : AppTheme.textPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Key-Value display helper (.kv)
Widget mockupKeyValue(String label, String value, {bool isEmphasized = false}) {
  return Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Text(label, style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary)),
      Text(
        value,
        style: TextStyle(
          fontSize: 13.5,
          fontWeight: isEmphasized ? FontWeight.w600 : FontWeight.w500,
          color: AppTheme.textPrimary,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    ],
  );
}

/// Warning notice banner (.warn)
Widget mockupWarningBanner(String text) {
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
    decoration: BoxDecoration(
      color: AppTheme.bgWarning,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Row(
      children: [
        const Icon(Icons.warning_amber_rounded, size: 18, color: AppTheme.textWarning),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontSize: 12.5, color: AppTheme.textWarning),
          ),
        ),
      ],
    ),
  );
}

/// 3 dots action icon for header (renders spacer if no handler is attached)
class MockupDotsAction extends StatelessWidget {
  final VoidCallback? onTap;
  final String tooltip;

  const MockupDotsAction({super.key, this.onTap, this.tooltip = 'Tùy chọn'});

  @override
  Widget build(BuildContext context) {
    if (onTap == null) {
      return const SizedBox(width: 44, height: 44);
    }
    return Tooltip(
      message: tooltip,
      child: Semantics(
        label: tooltip,
        button: true,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(22),
          child: const SizedBox(
            width: 44,
            height: 44,
            child: Icon(Icons.more_horiz, size: 21, color: AppTheme.textSecondary),
          ),
        ),
      ),
    );
  }
}

/// Section title helper
class MockupSectionTitle extends StatelessWidget {
  final String title;
  final Widget? trailing;

  const MockupSectionTitle({super.key, required this.title, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppTheme.textSecondary,
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// Input field styled strictly to DESIGN.md (.in)
class MockupTextField extends StatelessWidget {
  final TextEditingController? controller;
  final String? label;
  final String? hint;
  final Widget? prefix;
  final Widget? suffix;
  final bool obscureText;
  final TextInputType? keyboardType;
  final ValueChanged<String>? onChanged;
  final bool readOnly;
  final VoidCallback? onTap;

  const MockupTextField({
    super.key,
    this.controller,
    this.label,
    this.hint,
    this.prefix,
    this.suffix,
    this.obscureText = false,
    this.keyboardType,
    this.onChanged,
    this.readOnly = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppTheme.surface2,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppTheme.borderStrong, width: 0.5),
        ),
        child: Row(
          children: [
            if (prefix != null) ...[
              prefix!,
              const SizedBox(width: 8),
            ],
            Expanded(
              child: controller != null
                  ? TextField(
                      controller: controller,
                      obscureText: obscureText,
                      keyboardType: keyboardType,
                      readOnly: readOnly,
                      onChanged: onChanged,
                      style: const TextStyle(fontSize: 14, color: AppTheme.textPrimary),
                      decoration: InputDecoration(
                        isDense: true,
                        contentPadding: EdgeInsets.zero,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        disabledBorder: InputBorder.none,
                        errorBorder: InputBorder.none,
                        focusedErrorBorder: InputBorder.none,
                        hintText: hint,
                        hintStyle: const TextStyle(fontSize: 13.5, color: AppTheme.textMuted),
                      ),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (label != null)
                          Text(
                            label!,
                            style: const TextStyle(fontSize: 11.5, color: AppTheme.textMuted),
                          ),
                        Text(
                          hint ?? '',
                          style: const TextStyle(fontSize: 14, color: AppTheme.textPrimary),
                        ),
                      ],
                    ),
            ),
            if (suffix != null) suffix!,
          ],
        ),
      ),
    );
  }
}


