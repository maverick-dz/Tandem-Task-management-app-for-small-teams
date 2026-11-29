import 'package:flutter/material.dart';

class TandemColors {
  static const background = Color(0xFFF8F6EF);
  static const surface = Color(0xFFFFFEF7);
  static const border = Color(0xFFD7DDCE);
  static const ink = Color(0xFF182923);
  static const muted = Color(0xFF6B7972);
  static const green = Color(0xFF00784F);
  static const greenDark = Color(0xFF006B47);
  static const greenLight = Color(0xFFB7E9D1);
  static const greenPale = Color(0xFFE6F6EB);
  static const overdue = Color(0xFFE4E2DC);
  static const pink = Color(0xFFF1BFC1);
  static const blue = Color(0xFFAADCE6);
  static const yellow = Color(0xFFF0E6AE);
  static const lavender = Color(0xFFC5CFF0);
}

class TandemPanel extends StatelessWidget {
  const TandemPanel({super.key, required this.child, this.padding = const EdgeInsets.all(14)});

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: TandemColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: TandemColors.border),
        boxShadow: const [
          BoxShadow(color: Color(0x120E3426), blurRadius: 13, offset: Offset(0, 5)),
        ],
      ),
      child: child,
    );
  }
}

class MemberAvatar extends StatelessWidget {
  const MemberAvatar({super.key, required this.name, this.size = 34});

  final String name;
  final double size;

  Color get _color {
    switch (name.toLowerCase()) {
      case 'lina':
        return TandemColors.pink;
      case 'omar':
        return TandemColors.blue;
      case 'sara':
        return TandemColors.yellow;
      case 'yacine':
        return TandemColors.lavender;
      default:
        return TandemColors.greenLight;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: _color, shape: BoxShape.circle),
      child: Text(
        name.isEmpty ? '?' : name.substring(0, 1).toUpperCase(),
        style: TextStyle(
          color: TandemColors.ink,
          fontWeight: FontWeight.w700,
          fontSize: size * .38,
        ),
      ),
    );
  }
}

class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(text, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: TandemColors.ink)),
        const Spacer(),
        if (trailing != null) trailing!,
      ],
    );
  }
}

class ChoicePill extends StatelessWidget {
  const ChoicePill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.leading,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? TandemColors.greenLight : TandemColors.surface,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: selected ? TandemColors.green : TandemColors.border),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (leading != null) ...[leading!, const SizedBox(width: 7)],
            Text(label, style: const TextStyle(color: TandemColors.ink, fontSize: 12, fontWeight: FontWeight.w600)),
          ]),
        ),
      ),
    );
  }
}

class PrimaryActionButton extends StatelessWidget {
  const PrimaryActionButton({super.key, required this.label, required this.onPressed, this.icon});

  final String label;
  final VoidCallback onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: TandemColors.green,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
          if (icon != null) ...[Icon(icon, size: 17), const SizedBox(width: 6)],
          Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
        ]),
      ),
    );
  }
}

String shortDate(DateTime value) {
  const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  return '${weekdays[value.weekday - 1]} ${value.day.toString().padLeft(2, '0')}';
}

String longDate(DateTime value) {
  const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  return '${weekdays[value.weekday - 1]} ${value.day} ${months[value.month - 1]}';
}

String commentTime(DateTime value) {
  const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  final hour = value.hour.toString().padLeft(2, '0');
  final minute = value.minute.toString().padLeft(2, '0');
  return '${weekdays[value.weekday - 1]} $hour:$minute';
}
