import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/glass_widgets.dart';
import '../domain/mentor_models.dart';

/// Monthly Schedule Calendar & Upcoming Mentorship Sessions (Reference #3 right).
class MyScheduleScreen extends ConsumerStatefulWidget {
  const MyScheduleScreen({super.key});

  @override
  ConsumerState<MyScheduleScreen> createState() => _MyScheduleScreenState();
}

class _MyScheduleScreenState extends ConsumerState<MyScheduleScreen> {
  late DateTime _visibleMonth;
  late DateTime _selectedDate;

  static const _months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  static const _shortMonths = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _visibleMonth = DateTime(now.year, now.month);
    _selectedDate = DateTime(now.year, now.month, now.day);
  }

  void _shiftMonth(int delta) {
    setState(() {
      _visibleMonth = DateTime(_visibleMonth.year, _visibleMonth.month + delta);
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(mentorsProvider);
    final notifier = ref.read(mentorsProvider.notifier);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bookedDays = <int>{
      for (final b in state.bookings)
        if (b.statusLabel == 'CONFIRMED' &&
            b.date.year == _visibleMonth.year &&
            b.date.month == _visibleMonth.month)
          b.date.day,
    };

    final daysInMonth = DateUtils.getDaysInMonth(_visibleMonth.year, _visibleMonth.month);
    final firstWeekdayOffset = DateTime(_visibleMonth.year, _visibleMonth.month, 1).weekday - 1;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: MeshGradientBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 16, 4),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'My Schedule',
                            style: TextStyle(
                              fontSize: 12,
                              color: isDark ? Colors.white60 : Colors.black54,
                            ),
                          ),
                          Text(
                            '${_months[_visibleMonth.month - 1]} ${_visibleMonth.year}',
                            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                          ),
                        ],
                      ),
                    ),
                    _CircleNavButton(
                      icon: Icons.chevron_left_rounded,
                      onTap: () => _shiftMonth(-1),
                    ),
                    const SizedBox(width: 8),
                    _CircleNavButton(
                      icon: Icons.chevron_right_rounded,
                      onTap: () => _shiftMonth(1),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
                  children: [
                    // Monthly Calendar Card
                    GlassContainer(
                      borderRadius: 24,
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: const ['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su']
                                .map(
                                  (d) => SizedBox(
                                    width: 34,
                                    child: Center(
                                      child: Text(
                                        d,
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.grey,
                                        ),
                                      ),
                                    ),
                                  ),
                                )
                                .toList(),
                          ),
                          const SizedBox(height: 10),
                          GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 7,
                              mainAxisSpacing: 6,
                              crossAxisSpacing: 4,
                              childAspectRatio: 1.0,
                            ),
                            itemCount: firstWeekdayOffset + daysInMonth,
                            itemBuilder: (context, idx) {
                              if (idx < firstWeekdayOffset) return const SizedBox.shrink();
                              final day = idx - firstWeekdayOffset + 1;
                              final date = DateTime(_visibleMonth.year, _visibleMonth.month, day);
                              final isSelected = _selectedDate.year == date.year &&
                                  _selectedDate.month == date.month &&
                                  _selectedDate.day == date.day;
                              final hasBooking = bookedDays.contains(day);

                              return InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: () => setState(() => _selectedDate = date),
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? const Color(0xFFF97316)
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        '$day',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: isSelected || hasBooking
                                              ? FontWeight.w800
                                              : FontWeight.w500,
                                          color: isSelected ? Colors.white : null,
                                        ),
                                      ),
                                      if (hasBooking && !isSelected)
                                        Container(
                                          margin: const EdgeInsets.only(top: 2),
                                          width: 5,
                                          height: 5,
                                          decoration: const BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: Color(0xFFF97316),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Upcoming',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                        ),
                        Text(
                          '${state.bookings.length} sessions',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFF97316),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ...state.bookings.map((bk) {
                      final isCancelled =
                          bk.statusLabel == 'REFUNDED' || bk.statusLabel == 'CANCELLED';
                      final dateText =
                          '${bk.date.day} ${_shortMonths[bk.date.month - 1]}';
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: GlassContainer(
                          borderRadius: 20,
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 4,
                                height: 64,
                                decoration: BoxDecoration(
                                  color: isCancelled ? Colors.grey : bk.accentColor,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: bk.accentColor.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  bk.bookingType == MentorBookingType.fullDay
                                      ? Icons.work_history_rounded
                                      : Icons.videocam_rounded,
                                  color: bk.accentColor,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: Text(
                                            bk.topic,
                                            style: const TextStyle(
                                              fontSize: 14.5,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                        Text(
                                          bk.timeLabel,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 2),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: Text(
                                            bk.mentorName,
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: isDark ? Colors.white60 : Colors.black54,
                                            ),
                                          ),
                                        ),
                                        Text(
                                          '$dateText · ₹${bk.amountInr}',
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            color: isDark ? Colors.white60 : Colors.black54,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    if (isCancelled)
                                      Text(
                                        bk.refundStatusLabel ?? bk.statusLabel,
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                          color: Color(0xFFF59E0B),
                                        ),
                                      )
                                    else
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 6,
                                        children: [
                                          _MiniActionChip(
                                            icon: Icons.videocam_outlined,
                                            label: 'Meet (Preview)',
                                            color: const Color(0xFF10B981),
                                            onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                                              SnackBar(content: Text('Meet Link: ${bk.meetLink}')),
                                            ),
                                          ),
                                          _MiniActionChip(
                                            icon: Icons.description_outlined,
                                            label: 'Notion Notes',
                                            color: const Color(0xFF6366F1),
                                            onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                                              SnackBar(
                                                content: Text('Notion Notes: ${bk.notionPageUrl}'),
                                              ),
                                            ),
                                          ),
                                          _MiniActionChip(
                                            icon: Icons.cancel_outlined,
                                            label: 'Cancel',
                                            color: const Color(0xFFEF4444),
                                            onTap: () {
                                              notifier.cancelBooking(bk.id);
                                              ScaffoldMessenger.of(context).showSnackBar(
                                                const SnackBar(
                                                  content: Text(
                                                    'Cancelled (>24h policy: full refund initiated)',
                                                  ),
                                                ),
                                              );
                                            },
                                          ),
                                        ],
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CircleNavButton extends StatelessWidget {
  const _CircleNavButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: isDark
              ? Colors.white.withValues(alpha: 0.10)
              : Colors.black.withValues(alpha: 0.06),
        ),
        child: Icon(icon, size: 20),
      ),
    );
  }
}

class _MiniActionChip extends StatelessWidget {
  const _MiniActionChip({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color),
            ),
          ],
        ),
      ),
    );
  }
}
