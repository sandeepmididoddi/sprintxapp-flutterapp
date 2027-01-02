import 'package:flutter/material.dart';

import '../../../../core/theme/glass_widgets.dart';
import '../../domain/events_models.dart';

/// Dynamic daily-updating **Events Calendar** featuring:
/// - Clean horizontal **Week Date Strip** (`< Sun 3  Mon 4  Tue 5 ... >`) with glowing active pill
/// - Expandable **Full Month Calendar Grid** (`Month` toggle) showing daily event counts & status dots
/// - Tracks **Upcoming** (purple), **Prebooked** (emerald), **Past** (slate), & **Cancelled** (red)
class EventsCalendarSection extends StatefulWidget {
  const EventsCalendarSection({
    super.key,
    required this.events,
    required this.tickets,
    required this.selectedDate,
    required this.onSelectDate,
  });

  final List<EventItem> events;
  final List<EventTicketRecord> tickets;
  final DateTime? selectedDate;
  final ValueChanged<DateTime?> onSelectDate;

  @override
  State<EventsCalendarSection> createState() => _EventsCalendarSectionState();
}

class _EventsCalendarSectionState extends State<EventsCalendarSection> {
  static const List<String> _weekdays = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
  static const List<String> _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  static const List<String> _monthsFull = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December',
  ];

  bool _showMonthGrid = false;
  late DateTime _anchorDate;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _anchorDate = DateTime(now.year, now.month, now.day);
  }

  static DateTime _dayOnly(DateTime d) {
    final l = d.toLocal();
    return DateTime(l.year, l.month, l.day);
  }

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  Map<DateTime, _DayMeta> _buildMeta() {
    final today = _dayOnly(DateTime.now());
    final map = <DateTime, _DayMeta>{};

    for (final ev in widget.events) {
      final d = _dayOnly(ev.startsAt);
      final cur = map[d] ?? const _DayMeta();
      final isPast = d.isBefore(today);
      map[d] = cur.copyWith(
        eventCount: cur.eventCount + 1,
        hasUpcoming: cur.hasUpcoming || (!isPast && !ev.isCancelled),
        hasPast: cur.hasPast || isPast,
        hasCancelled: cur.hasCancelled || ev.isCancelled,
      );
    }

    for (final t in widget.tickets) {
      final ev = widget.events.where((e) => e.id == t.eventId).firstOrNull;
      final raw = t.eventStartsAt ?? ev?.startsAt ?? t.bookedAt;
      final d = _dayOnly(raw);
      final cur = map[d] ?? const _DayMeta();
      final isPrebooked = t.status == 'VALID' || t.status == 'CHECKED_IN';
      map[d] = cur.copyWith(
        prebookedCount: cur.prebookedCount + (isPrebooked ? 1 : 0),
        hasPast: cur.hasPast || d.isBefore(today),
        hasCancelled: cur.hasCancelled || t.isCancelledOrRefunded,
      );
    }
    return map;
  }

  void _shiftPeriod(int delta) {
    setState(() {
      if (_showMonthGrid) {
        _anchorDate = DateTime(_anchorDate.year, _anchorDate.month + delta, 1);
      } else {
        _anchorDate = _anchorDate.add(Duration(days: delta * 7));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final titleColor = isDark ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A);
    final subColor = isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569);
    final today = _dayOnly(DateTime.now());
    final meta = _buildMeta();

    // Summary stats for selected day or visible month
    int upcomingTotal = 0;
    int prebookedTotal = 0;
    int pastTotal = 0;
    for (final entry in meta.entries) {
      final matchScope = widget.selectedDate != null
          ? _sameDay(entry.key, widget.selectedDate!)
          : (entry.key.year == _anchorDate.year && entry.key.month == _anchorDate.month);
      if (!matchScope) continue;
      if (entry.value.hasUpcoming) upcomingTotal += entry.value.eventCount;
      if (entry.value.hasPast) pastTotal += entry.value.eventCount > 0 ? entry.value.eventCount : 1;
      prebookedTotal += entry.value.prebookedCount;
    }

    final headerLabel = _showMonthGrid
        ? '${_monthsFull[_anchorDate.month - 1]} ${_anchorDate.year}'
        : '${_months[_anchorDate.month - 1]} ${_anchorDate.year}';

    return GlassContainer(
      margin: const EdgeInsets.only(bottom: 14),
      borderRadius: 24,
      blurSigma: 12,
      tintColor: isDark
          ? const Color(0xFF100E20).withValues(alpha: 0.72)
          : Colors.white.withValues(alpha: 0.78),
      borderColor: isDark
          ? primary.withValues(alpha: 0.34)
          : Colors.white.withValues(alpha: 0.94),
      boxShadow: [
        BoxShadow(
          color: primary.withValues(alpha: isDark ? 0.18 : 0.08),
          blurRadius: 18,
          offset: const Offset(0, 6),
        ),
      ],
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top control row: Month title + Today + All Dates + Week/Month toggle
          Row(
            children: [
              Icon(Icons.calendar_month_rounded, size: 17, color: primary),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  headerLabel,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: titleColor,
                  ),
                ),
              ),
              if (widget.selectedDate != null)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(999),
                    onTap: () => widget.onSelectDate(null),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(
                        color: primary.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        'All Dates',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: primary,
                        ),
                      ),
                    ),
                  ),
                ),
              InkWell(
                borderRadius: BorderRadius.circular(999),
                onTap: () => setState(() => _showMonthGrid = !_showMonthGrid),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.10)
                        : const Color(0xFF0F172A).withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.18)
                          : Colors.black.withValues(alpha: 0.08),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _showMonthGrid ? Icons.view_week_rounded : Icons.grid_view_rounded,
                        size: 13,
                        color: titleColor,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        _showMonthGrid ? 'Week' : 'Month',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: titleColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Body: Week Strip OR Full Month Grid
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            child: _showMonthGrid
                ? _buildMonthGrid(context, meta, today, primary, titleColor, subColor, isDark)
                : _buildWeekStrip(context, meta, today, primary, titleColor, subColor, isDark),
          ),

          const SizedBox(height: 10),
          // Status legend & live counters
          Wrap(
            spacing: 10,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _LegendDot(color: primary, label: '$upcomingTotal Upcoming', textColor: subColor),
              _LegendDot(
                color: const Color(0xFF10B981),
                label: '$prebookedTotal Prebooked',
                textColor: subColor,
              ),
              _LegendDot(
                color: const Color(0xFF94A3B8),
                label: '$pastTotal Past',
                textColor: subColor,
              ),
              InkWell(
                onTap: () {
                  setState(() => _anchorDate = today);
                  widget.onSelectDate(null);
                },
                child: Text(
                  'Jump Today',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: primary,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildWeekStrip(
    BuildContext context,
    Map<DateTime, _DayMeta> meta,
    DateTime today,
    Color primary,
    Color titleColor,
    Color subColor,
    bool isDark,
  ) {
    final startOfWeek = _anchorDate.subtract(Duration(days: _anchorDate.weekday % 7));
    return Row(
      children: [
        _ArrowBtn(icon: Icons.chevron_left_rounded, onTap: () => _shiftPeriod(-1), color: titleColor),
        Expanded(
          child: Row(
            children: List.generate(7, (idx) {
              final day = startOfWeek.add(Duration(days: idx));
              final info = meta[day];
              final isSelected =
                  widget.selectedDate != null && _sameDay(day, widget.selectedDate!);
              final isToday = _sameDay(day, today);
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => widget.onSelectDate(isSelected ? null : day),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        gradient: isSelected
                            ? LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [primary, const Color(0xFF4F46E5)],
                              )
                            : null,
                        color: isSelected
                            ? null
                            : (isDark
                                ? Colors.white.withValues(alpha: isToday ? 0.14 : 0.06)
                                : Colors.white.withValues(alpha: isToday ? 0.92 : 0.60)),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isSelected
                              ? primary.withValues(alpha: 0.9)
                              : (isToday
                                  ? primary.withValues(alpha: 0.55)
                                  : (isDark
                                      ? Colors.white.withValues(alpha: 0.12)
                                      : Colors.black.withValues(alpha: 0.06))),
                        ),
                        boxShadow: isSelected
                            ? [
                                BoxShadow(
                                  color: primary.withValues(alpha: 0.42),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ]
                            : null,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _weekdays[day.weekday % 7],
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              color: isSelected ? Colors.white.withValues(alpha: 0.88) : subColor,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${day.day}',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: isSelected ? Colors.white : titleColor,
                            ),
                          ),
                          const SizedBox(height: 4),
                          _StatusDots(info: info, selected: isSelected, primary: primary),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
        _ArrowBtn(icon: Icons.chevron_right_rounded, onTap: () => _shiftPeriod(1), color: titleColor),
      ],
    );
  }

  Widget _buildMonthGrid(
    BuildContext context,
    Map<DateTime, _DayMeta> meta,
    DateTime today,
    Color primary,
    Color titleColor,
    Color subColor,
    bool isDark,
  ) {
    final first = DateTime(_anchorDate.year, _anchorDate.month, 1);
    final daysInMonth = DateTime(_anchorDate.year, _anchorDate.month + 1, 0).day;
    final leadingBlanks = first.weekday % 7;
    final totalCells = ((leadingBlanks + daysInMonth + 6) ~/ 7) * 7;

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _ArrowBtn(icon: Icons.chevron_left_rounded, onTap: () => _shiftPeriod(-1), color: titleColor),
            Expanded(
              child: Row(
                children: _weekdays
                    .map(
                      (w) => Expanded(
                        child: Center(
                          child: Text(
                            w.substring(0, 2),
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: subColor,
                            ),
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
            _ArrowBtn(icon: Icons.chevron_right_rounded, onTap: () => _shiftPeriod(1), color: titleColor),
          ],
        ),
        const SizedBox(height: 6),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 7,
            mainAxisSpacing: 4,
            crossAxisSpacing: 4,
            childAspectRatio: 1.02,
          ),
          itemCount: totalCells,
          itemBuilder: (_, idx) {
            final dayNum = idx - leadingBlanks + 1;
            if (dayNum < 1 || dayNum > daysInMonth) return const SizedBox.shrink();
            final day = DateTime(_anchorDate.year, _anchorDate.month, dayNum);
            final info = meta[day];
            final isSelected =
                widget.selectedDate != null && _sameDay(day, widget.selectedDate!);
            final isToday = _sameDay(day, today);
            final hasAny = info != null && info.totalMarkers > 0;

            return InkWell(
              borderRadius: BorderRadius.circular(11),
              onTap: () => widget.onSelectDate(isSelected ? null : day),
              child: Container(
                decoration: BoxDecoration(
                  color: isSelected
                      ? primary
                      : (hasAny
                          ? primary.withValues(alpha: isDark ? 0.16 : 0.10)
                          : (isDark
                              ? Colors.white.withValues(alpha: 0.04)
                              : Colors.black.withValues(alpha: 0.025))),
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(
                    color: isSelected
                        ? primary
                        : (isToday
                            ? primary.withValues(alpha: 0.72)
                            : Colors.transparent),
                    width: isToday ? 1.4 : 1.0,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '$dayNum',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: isSelected || hasAny || isToday
                            ? FontWeight.w800
                            : FontWeight.w500,
                        color: isSelected ? Colors.white : titleColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    if (info != null && info.eventCount > 0)
                      _StatusDots(info: info, selected: isSelected, primary: primary)
                    else
                      const SizedBox(height: 5),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _DayMeta {
  const _DayMeta({
    this.eventCount = 0,
    this.prebookedCount = 0,
    this.hasUpcoming = false,
    this.hasPast = false,
    this.hasCancelled = false,
  });

  final int eventCount;
  final int prebookedCount;
  final bool hasUpcoming;
  final bool hasPast;
  final bool hasCancelled;

  int get totalMarkers => eventCount + prebookedCount;

  _DayMeta copyWith({
    int? eventCount,
    int? prebookedCount,
    bool? hasUpcoming,
    bool? hasPast,
    bool? hasCancelled,
  }) {
    return _DayMeta(
      eventCount: eventCount ?? this.eventCount,
      prebookedCount: prebookedCount ?? this.prebookedCount,
      hasUpcoming: hasUpcoming ?? this.hasUpcoming,
      hasPast: hasPast ?? this.hasPast,
      hasCancelled: hasCancelled ?? this.hasCancelled,
    );
  }
}

class _StatusDots extends StatelessWidget {
  const _StatusDots({
    required this.info,
    required this.selected,
    required this.primary,
  });

  final _DayMeta? info;
  final bool selected;
  final Color primary;

  @override
  Widget build(BuildContext context) {
    final dots = <Color>[];
    if (info != null) {
      if (info!.hasUpcoming) dots.add(selected ? Colors.white : primary);
      if (info!.prebookedCount > 0) dots.add(const Color(0xFF10B981));
      if (info!.hasCancelled) dots.add(const Color(0xFFEF4444));
      if (info!.hasPast && !info!.hasUpcoming) dots.add(const Color(0xFF94A3B8));
    }
    if (dots.isEmpty) return const SizedBox(height: 5);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: dots
          .take(3)
          .map(
            (c) => Container(
              width: 4.5,
              height: 4.5,
              margin: const EdgeInsets.symmetric(horizontal: 1),
              decoration: BoxDecoration(shape: BoxShape.circle, color: c),
            ),
          )
          .toList(),
    );
  }
}

class _ArrowBtn extends StatelessWidget {
  const _ArrowBtn({required this.icon, required this.onTap, required this.color});

  final IconData icon;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: SizedBox(
        width: 28,
        height: 42,
        child: Icon(icon, size: 20, color: color),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({
    required this.color,
    required this.label,
    required this.textColor,
  });

  final Color color;
  final String label;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 6.5,
          height: 6.5,
          decoration: BoxDecoration(shape: BoxShape.circle, color: color),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: textColor),
        ),
      ],
    );
  }
}
