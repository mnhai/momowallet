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
  Size get preferredSize => const Size.fromHeight(40);

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppTheme.surface2,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          if (leftIcon != null)
            Semantics(
              label: 'Quay lại',
              button: true,
              child: InkWell(
                onTap: onBack ?? () => Navigator.of(context).maybePop(),
                borderRadius: BorderRadius.circular(16),
                child: Padding(
                  padding: const EdgeInsets.all(4.0),
                  child: Icon(leftIcon, size: 18, color: AppTheme.textSecondary),
                ),
              ),
            )
          else
            const SizedBox(width: 26),
          Expanded(
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: AppTheme.textPrimary,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (rightAction != null)
            rightAction!
          else
            const SizedBox(width: 26),
        ],
      ),
    );
  }
}

/// Standard Card (.cd): background surface1, radius 10px, padding 8px 10px, border 0.5px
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
    this.padding = const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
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
    this.padding = const EdgeInsets.all(12),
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
          padding: const EdgeInsets.symmetric(vertical: 8),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          textStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500),
        ),
        child: isLoading
            ? const SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 15, color: Colors.white),
                    const SizedBox(width: 6),
                  ],
                  Text(label),
                ],
              ),
      ),
    );
  }
}

/// Secondary Button (.b2): borderStrong, radius 8px, padding 7px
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
          padding: const EdgeInsets.symmetric(vertical: 7),
          side: const BorderSide(color: AppTheme.borderStrong, width: 0.5),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.normal),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 14, color: AppTheme.textSecondary),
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
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10,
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
    final row = Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        children: [
          Container(
            width: 26,
            height: 26,
            decoration: const BoxDecoration(
              color: AppTheme.bgAccent,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 14, color: AppTheme.textAccent),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontSize: 12, color: AppTheme.textPrimary),
                  overflow: TextOverflow.ellipsis,
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 1),
                  Text(
                    subtitle!,
                    style: const TextStyle(fontSize: 10.5, color: AppTheme.textSecondary),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) trailing!,
        ],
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
        color: AppTheme.borderStrong.withOpacity(0.15),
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
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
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
            fontSize: 11,
            fontWeight: isSelected ? FontWeight.w500 : FontWeight.normal,
            color: isSelected ? AppTheme.onAccent : AppTheme.textPrimary,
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
      Text(label, style: const TextStyle(fontSize: 11.5, color: AppTheme.textSecondary)),
      Text(
        value,
        style: TextStyle(
          fontSize: 12,
          fontWeight: isEmphasized ? FontWeight.w500 : FontWeight.normal,
          color: AppTheme.textPrimary,
        ),
      ),
    ],
  );
}

/// Warning notice banner (.warn)
Widget mockupWarningBanner(String text) {
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
    decoration: BoxDecoration(
      color: AppTheme.bgWarning,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Row(
      children: [
        const Icon(Icons.warning_amber_rounded, size: 16, color: AppTheme.textWarning),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontSize: 11, color: AppTheme.textWarning),
          ),
        ),
      ],
    ),
  );
}

/// 3 dots action icon for header
class MockupDotsAction extends StatelessWidget {
  final VoidCallback? onTap;

  const MockupDotsAction({super.key, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Tùy chọn',
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: const Padding(
          padding: EdgeInsets.all(4.0),
          child: Icon(Icons.more_horiz, size: 18, color: AppTheme.textSecondary),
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
      padding: const EdgeInsets.only(top: 6, bottom: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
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
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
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
                      style: const TextStyle(fontSize: 12, color: AppTheme.textPrimary),
                      decoration: InputDecoration(
                        isDense: true,
                        contentPadding: EdgeInsets.zero,
                        border: InputBorder.none,
                        hintText: hint,
                        hintStyle: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
                      ),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (label != null)
                          Text(
                            label!,
                            style: const TextStyle(fontSize: 10, color: AppTheme.textMuted),
                          ),
                        Text(
                          hint ?? '',
                          style: const TextStyle(fontSize: 12, color: AppTheme.textPrimary),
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


