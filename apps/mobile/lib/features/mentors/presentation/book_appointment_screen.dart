import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/glass_widgets.dart';
import '../../../core/widgets/sprintx_avatar.dart';
import '../../auth/application/auth_providers.dart';
import '../../membership/presentation/payment_result_screen.dart';
import '../../payments/domain/payment_methods_models.dart';
import '../../payments/presentation/payment_methods_screen.dart';
import '../domain/mentor_models.dart';
import 'my_schedule_screen.dart';
import '../../../core/widgets/sprintx_alert_toast.dart';

/// Full-screen Liquid Glass Appointment Booking page:
/// - Green date/slots when available
/// - Gray transparent "Not Available" when already booked
/// - "Not available today" card when mentor has no slots on chosen date
class BookAppointmentScreen extends ConsumerStatefulWidget {
  const BookAppointmentScreen({super.key, required this.mentor});

  final MentorProfileItem mentor;

  @override
  ConsumerState<BookAppointmentScreen> createState() => _BookAppointmentScreenState();
}

class _BookAppointmentScreenState extends ConsumerState<BookAppointmentScreen> {
  MentorBookingType _bookingType = MentorBookingType.hourly;
  late DateTime _selectedDate;
  String? _selectedTime;
  String _selectedTopic = 'Pitch Deck Review';
  bool _remindOneHour = true;

  static const _topics = [
    'Pitch Deck Review',
    'Ideation Strategy',
    'Investor Connect',
    'GTM & Growth',
  ];

  static const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  late final List<DateTime> _dates = List.generate(
    10,
    (i) => DateTime.now().add(Duration(days: i)),
  );

  @override
  void initState() {
    super.initState();
    _selectedDate = _dates.first;
    _pickFirstOpenSlot();
  }

  void _pickFirstOpenSlot() {
    final slots = generateSlotsForDay(
      _selectedDate,
      _bookingType,
      mentorId: widget.mentor.id,
    );
    final openSlot = slots.where((s) => s.status == MentorSlotStatus.open).firstOrNull;
    _selectedTime = openSlot?.timeLabel;
  }

  void _jumpToNextAvailableDay() {
    for (final d in _dates) {
      if (getMentorDayAvailability(d, widget.mentor) == MentorDayAvailability.available) {
        setState(() {
          _selectedDate = d;
          _pickFirstOpenSlot();
        });
        return;
      }
    }
  }

  Future<void> _confirmBooking() async {
    final notifier = ref.read(mentorsProvider.notifier);
    if (!notifier.canBookToday) {
      showSprintXSnack(context, 'Pilot daily limit (3 bookings/day) reached to protect free-tier quotas.');
      return;
    }
    if (_selectedTime == null) {
      showSprintXSnack(context, 'No available slot selected. Pick a green date & slot.');
      return;
    }

    final amountInr = _bookingType == MentorBookingType.fullDay
        ? widget.mentor.dailyRateInr
        : widget.mentor.hourlyRateInr;
    final draftEmail = ref.read(onboardingDraftProvider).email;

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (payCtx) => PaymentMethodsScreen(
          intent: PaymentIntent(
            purpose: PaymentPurpose.mentor,
            title: '${widget.mentor.name} · $_selectedTopic',
            subtitle:
                '${_selectedDate.day}/${_selectedDate.month} · $_selectedTime (${_bookingType == MentorBookingType.fullDay ? 'Full Day' : 'Hourly'})',
            referenceId: widget.mentor.id,
            baseAmountInr: amountInr,
            defaultEmail: draftEmail,
            promos: const [
              PaymentPromo(code: 'DEMO15', label: '15% OFF Mentorship', isPercent: true, value: 15),
            ],
            onConfirmCheckout: (res) async {
              final nav = Navigator.of(payCtx);
              if (res.outcome == PaymentOutcome.success) {
                final record = notifier.addBooking(
                  mentor: widget.mentor,
                  date: _selectedDate,
                  timeLabel: _selectedTime!,
                  bookingType: _bookingType,
                  topic: _selectedTopic,
                  remindOneHourBefore: _remindOneHour,
                );
                await nav.push(
                  MaterialPageRoute<void>(
                    builder: (_) => PaymentResultScreen(
                      outcome: PaymentOutcome.success,
                      planName: '${record.mentorName} · ${record.topic}',
                      amountInr: res.totalInr,
                      paymentMethod: res.paymentMethodLabel,
                      isAutoPay: false,
                      latencySeconds: res.latencySeconds,
                    ),
                  ),
                );
                nav.pushReplacement(
                  MaterialPageRoute<void>(builder: (_) => const MyScheduleScreen()),
                );
              } else {
                await nav.push(
                  MaterialPageRoute<void>(
                    builder: (_) => PaymentResultScreen(
                      outcome: res.outcome,
                      planName: '${widget.mentor.name} · $_selectedTopic',
                      amountInr: res.totalInr,
                      paymentMethod: res.paymentMethodLabel,
                      isAutoPay: false,
                    ),
                  ),
                );
              }
            },
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final mentor = widget.mentor;
    final isBookmarked = ref.watch(mentorsProvider).bookmarkedIds.contains(mentor.id);
    final slots = generateSlotsForDay(
      _selectedDate,
      _bookingType,
      mentorId: mentor.id,
    );
    final openCount = slots.where((s) => s.status == MentorSlotStatus.open).length;
    final isDayUnavailable = slots.isEmpty;
    final priceInr = _bookingType == MentorBookingType.fullDay
        ? mentor.dailyRateInr
        : mentor.hourlyRateInr;
    final feeInr = (priceInr * mentor.commissionPercent) ~/ 100;

    return Scaffold(
      backgroundColor: SprintXGlassColors.opaqueCanvas(Theme.of(context).brightness),
      body: MeshGradientBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
                    ),
                    const Expanded(
                      child: Center(
                        child: Text(
                          'Mentor Availability & Booking',
                          style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => ref.read(mentorsProvider.notifier).toggleBookmark(mentor.id),
                      icon: Icon(
                        isBookmarked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                        color: isBookmarked ? const Color(0xFFEC4899) : null,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 30),
                  children: [
                    // Mentor Summary Card
                    GlassContainer(
                      borderRadius: 22,
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          SprintXAvatar(
                            name: mentor.name,
                            role: 'Mentor',
                            avatarKey: mentor.id == 'm1'
                                ? 'mentor_m'
                                : mentor.id == 'm2'
                                    ? 'mentor_f'
                                    : mentor.id == 'm3'
                                        ? 'founder_m'
                                        : 'student_f',
                            radius: 26,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        mentor.name,
                                        style: const TextStyle(
                                          fontSize: 15.5,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                    if (mentor.isVerified) ...[
                                      const SizedBox(width: 5),
                                      const Icon(
                                        Icons.verified_rounded,
                                        color: Color(0xFF10B981),
                                        size: 16,
                                      ),
                                    ],
                                  ],
                                ),
                                Text(
                                  mentor.companyRole,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: isDark ? Colors.white60 : Colors.black54,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '★ ${mentor.rating} · ${mentor.city}',
                                  style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    // Hourly vs Full Day
                    Row(
                      children: [
                        Expanded(
                          child: _TypePill(
                            title: 'Hourly Slot',
                            subtitle: '₹${mentor.hourlyRateInr}/hr',
                            selected: _bookingType == MentorBookingType.hourly,
                            onTap: () => setState(() {
                              _bookingType = MentorBookingType.hourly;
                              _pickFirstOpenSlot();
                            }),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _TypePill(
                            title: 'Full Day',
                            subtitle: '₹${mentor.dailyRateInr}/day',
                            selected: _bookingType == MentorBookingType.fullDay,
                            onTap: () => setState(() {
                              _bookingType = MentorBookingType.fullDay;
                              _pickFirstOpenSlot();
                            }),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    // Color-coded legend
                    Row(
                      children: const [
                        _LegendDot(color: Color(0xFF10B981), label: 'Available'),
                        SizedBox(width: 16),
                        _LegendDot(color: Colors.grey, label: 'Booked / Not available'),
                      ],
                    ),
                    const SizedBox(height: 12),
                    // Calendar Date Strip (Green = Available, Gray transparent = Unavailable)
                    SizedBox(
                      height: 82,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: _dates.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 10),
                        itemBuilder: (context, idx) {
                          final d = _dates[idx];
                          final avail = getMentorDayAvailability(d, mentor);
                          final isOpen = avail == MentorDayAvailability.available;
                          final selected = d.day == _selectedDate.day && d.month == _selectedDate.month;

                          final bgColor = selected
                              ? (isOpen ? const Color(0xFF10B981) : Colors.grey.shade600)
                              : (isOpen
                                  ? const Color(0xFF10B981).withValues(alpha: 0.14)
                                  : Colors.grey.withValues(alpha: 0.14));

                          final borderColor = selected
                              ? (isOpen ? const Color(0xFF059669) : Colors.grey.shade700)
                              : (isOpen
                                  ? const Color(0xFF10B981).withValues(alpha: 0.55)
                                  : Colors.grey.withValues(alpha: 0.35));

                          return InkWell(
                            borderRadius: BorderRadius.circular(18),
                            onTap: () {
                              setState(() {
                                _selectedDate = d;
                                _pickFirstOpenSlot();
                              });
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              width: 62,
                              decoration: BoxDecoration(
                                color: bgColor,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(color: borderColor, width: selected ? 2 : 1),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    _weekdays[d.weekday - 1],
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: selected
                                          ? Colors.white70
                                          : (isOpen ? const Color(0xFF047857) : Colors.grey),
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    '${d.day}',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                      color: selected
                                          ? Colors.white
                                          : (isOpen ? null : Colors.grey),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    isOpen ? 'Open' : 'Off',
                                    style: TextStyle(
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w700,
                                      color: selected
                                          ? Colors.white
                                          : (isOpen ? const Color(0xFF10B981) : Colors.grey),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Available Slots',
                          style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
                        ),
                        Text(
                          isDayUnavailable ? 'Not available today' : '$openCount green slots open',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: isDayUnavailable ? Colors.grey : const Color(0xFF10B981),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (isDayUnavailable)
                      GlassContainer(
                        borderRadius: 22,
                        tintColor: Colors.grey.withValues(alpha: 0.14),
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          children: [
                            const Icon(Icons.event_busy_rounded, size: 36, color: Colors.grey),
                            const SizedBox(height: 8),
                            const Text(
                              'Not available today',
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${mentor.name} has no open slots on this date.',
                              style: const TextStyle(fontSize: 12.5, color: Colors.grey),
                            ),
                            const SizedBox(height: 12),
                            OutlinedButton.icon(
                              onPressed: _jumpToNextAvailableDay,
                              icon: const Icon(Icons.calendar_today_rounded, size: 15),
                              label: const Text('Jump to next available day'),
                            ),
                          ],
                        ),
                      )
                    else
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 10,
                          crossAxisSpacing: 10,
                          childAspectRatio: 2.35,
                        ),
                        itemCount: slots.length,
                        itemBuilder: (context, idx) {
                          final slot = slots[idx];
                          final booked = slot.status == MentorSlotStatus.booked;
                          final selected = !booked && _selectedTime == slot.timeLabel;

                          return InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: booked
                                ? null
                                : () => setState(() => _selectedTime = slot.timeLabel),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                              decoration: BoxDecoration(
                                color: booked
                                    ? Colors.grey.withValues(alpha: 0.16)
                                    : (selected
                                        ? const Color(0xFF10B981)
                                        : const Color(0xFF10B981).withValues(alpha: 0.12)),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: booked
                                      ? Colors.grey.withValues(alpha: 0.32)
                                      : (selected
                                          ? const Color(0xFF047857)
                                          : const Color(0xFF10B981).withValues(alpha: 0.55)),
                                  width: selected ? 1.8 : 1,
                                ),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    slot.timeLabel,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      decoration: booked ? TextDecoration.lineThrough : null,
                                      color: booked
                                          ? Colors.grey
                                          : (selected ? Colors.white : const Color(0xFF047857)),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    booked ? 'Not Available' : (selected ? 'Selected ✓' : 'Available'),
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: booked
                                          ? Colors.grey
                                          : (selected ? Colors.white70 : const Color(0xFF10B981)),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    const SizedBox(height: 20),
                    const Text(
                      'Session Topic',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _topics.map((t) {
                        final selected = _selectedTopic == t;
                        return ChoiceChip(
                          label: Text(t, style: const TextStyle(fontSize: 12)),
                          selected: selected,
                          onSelected: (_) => setState(() => _selectedTopic = t),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14),
                    GlassContainer(
                      borderRadius: 18,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.notifications_active_outlined,
                            color: Color(0xFF10B981),
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Text(
                              'Remind me 1 hour before',
                              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                            ),
                          ),
                          Switch(
                            value: _remindOneHour,
                            activeThumbColor: const Color(0xFF10B981),
                            onChanged: (v) => setState(() => _remindOneHour = v),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    GlassContainer(
                      borderRadius: 18,
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Session Price (INR)'),
                              Text('₹$priceInr', style: const TextStyle(fontWeight: FontWeight.w800)),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Platform fee (${mentor.commissionPercent}% · ${mentor.commissionPercent == 15 ? 'Top mentor' : 'Standard'})',
                                style: const TextStyle(fontSize: 12, color: Colors.grey),
                              ),
                              Text(
                                '₹$feeInr included',
                                style: const TextStyle(fontSize: 12, color: Colors.grey),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: isDayUnavailable ? null : _confirmBooking,
                        icon: const Text(
                          'Confirm Booking',
                          style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
                        ),
                        label: const Icon(Icons.north_east_rounded, size: 18),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF10B981),
                          foregroundColor: Colors.white,
                          disabledBackgroundColor: Colors.grey.withValues(alpha: 0.35),
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24),
                          ),
                        ),
                      ),
                    ),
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

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(shape: BoxShape.circle, color: color),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}

class _TypePill extends StatelessWidget {
  const _TypePill({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
        decoration: BoxDecoration(
          color: selected
              ? const Color(0xFF6D28D9).withValues(alpha: 0.18)
              : (isDark
                  ? Colors.white.withValues(alpha: 0.06)
                  : Colors.white.withValues(alpha: 0.7)),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected
                ? const Color(0xFF7C3AED)
                : (isDark
                    ? Colors.white.withValues(alpha: 0.12)
                    : Colors.black.withValues(alpha: 0.08)),
            width: selected ? 1.6 : 1,
          ),
        ),
        child: Column(
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: selected ? const Color(0xFF7C3AED) : null,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 12,
                color: isDark ? Colors.white60 : Colors.black54,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
