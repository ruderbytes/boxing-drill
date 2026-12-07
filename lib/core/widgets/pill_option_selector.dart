import 'package:flutter/material.dart';

/// Select Option V2: Reusable pill-shaped option selector with elevated active card indicator.
class PillOptionSelector<T> extends StatelessWidget {
  const PillOptionSelector({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
    required this.labelBuilder,
  });

  final List<T> options;
  final T selected;
  final ValueChanged<T> onChanged;
  final String Function(T value) labelBuilder;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    // Track color: clean neutral grey container
    final trackColor = isDark
        ? const Color(0xFF1E2023)
        : const Color(0xFFE5E7EB);

    // Active elevated pill card color
    final activePillColor = isDark
        ? const Color(0xFF2E3339)
        : Colors.white;

    // Text colors
    final activeTextColor = isDark
        ? const Color(0xFFF9FAFB)
        : const Color(0xFF111827);
    final inactiveTextColor = isDark
        ? const Color(0xFF9CA3AF)
        : const Color(0xFF6B7280);

    return Container(
      height: 48,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: trackColor,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        children: [
          for (final option in options)
            Expanded(
              child: GestureDetector(
                onTap: () => onChanged(option),
                behavior: HitTestBehavior.opaque,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeInOut,
                  decoration: BoxDecoration(
                    color: option == selected ? activePillColor : Colors.transparent,
                    borderRadius: BorderRadius.circular(999),
                    boxShadow: option == selected
                        ? [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.06),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ]
                        : null,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    labelBuilder(option),
                    style: TextStyle(
                      color: option == selected ? activeTextColor : inactiveTextColor,
                      fontWeight: option == selected ? FontWeight.w700 : FontWeight.w500,
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
