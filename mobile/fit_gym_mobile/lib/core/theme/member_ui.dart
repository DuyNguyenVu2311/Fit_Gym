import 'package:flutter/material.dart';

import 'app_theme.dart';

class DesignBack extends StatelessWidget {
  const DesignBack({super.key});
  @override
  Widget build(BuildContext context) => const Align(
    alignment: Alignment.centerLeft,
    child: SizedBox(
      width: 24,
      height: 30,
      child: BackButton(
        color: AppTheme.muted,
        style: ButtonStyle(padding: WidgetStatePropertyAll(EdgeInsets.zero)),
      ),
    ),
  );
}

String designMoney(double value) =>
    '${value.toStringAsFixed(0).replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.')} ₫';

class SetDots extends StatelessWidget {
  const SetDots({super.key, required this.count, this.completed = 0});
  final int count, completed;
  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 4,
    children: List.generate(
      count,
      (index) => Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: index < completed ? AppTheme.accent : null,
          border: Border.all(
            color: index < completed
                ? AppTheme.accent
                : const Color(0xFF424244),
          ),
        ),
      ),
    ),
  );
}

class MemberSectionTitle extends StatelessWidget {
  const MemberSectionTitle(this.title, {super.key, this.trailing});
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(title, style: Theme.of(context).textTheme.titleLarge),
      ),
      ?trailing,
    ],
  );
}

class MemberPanel extends StatelessWidget {
  const MemberPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
  });
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Material(
    color: AppTheme.card,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: const BorderSide(color: AppTheme.line),
    ),
    clipBehavior: Clip.antiAlias,
    child: SizedBox(
      width: double.infinity,
      child: Padding(padding: padding, child: child),
    ),
  );
}

class MemberState extends StatelessWidget {
  const MemberState({
    super.key,
    required this.icon,
    required this.message,
    this.onRetry,
    this.actionLabel = 'Thử lại',
  });
  final IconData icon;
  final String message;
  final VoidCallback? onRetry;
  final String actionLabel;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 38, color: AppTheme.faint),
          const SizedBox(height: 16),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppTheme.muted),
          ),
          if (onRetry != null) ...[
            const SizedBox(height: 20),
            OutlinedButton(onPressed: onRetry, child: Text(actionLabel)),
          ],
        ],
      ),
    ),
  );
}

class MemberValueRow extends StatelessWidget {
  const MemberValueRow({
    super.key,
    required this.label,
    required this.value,
    this.valueColor,
  });
  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: Row(
      children: [
        Expanded(
          child: Text(label, style: const TextStyle(color: AppTheme.muted)),
        ),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              color: valueColor ?? AppTheme.ink,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    ),
  );
}

String memberDate(DateTime value) =>
    '${value.day.toString().padLeft(2, '0')}/${value.month.toString().padLeft(2, '0')}/${value.year}';

String memberDateTime(DateTime value) =>
    '${memberDate(value)} · ${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';

String memberMoney(double value) =>
    '${value.toStringAsFixed(0).replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.')} VND';
