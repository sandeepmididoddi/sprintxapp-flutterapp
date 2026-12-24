import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

const Color _kEventBlue = Color(0xFF1B4FE0);
const Color _kConfirmGreen = Color(0xFF22C96B);

class EventPreviewItem {
  const EventPreviewItem({
    required this.id,
    required this.dayLabel,
    required this.monthLabel,
    required this.title,
    required this.dateLine,
    required this.venue,
    required this.organizer,
    required this.pricePaise,
    required this.about,
  });

  final String id;
  final String dayLabel;
  final String monthLabel;
  final String title;
  final String dateLine;
  final String venue;
  final String organizer;
  final int pricePaise;
  final String about;

  String get formattedPrice {
    if (pricePaise == 0) return 'Free';
    final rupees = pricePaise / 100;
    return '₹${rupees.toStringAsFixed(pricePaise % 100 == 0 ? 0 : 2)}';
  }
}

const List<EventPreviewItem> kPreviewEvents = [
  EventPreviewItem(
    id: 'ev-1',
    dayLabel: '10',
    monthLabel: 'JUNE',
    title: 'AI & Robotics Innovation @T-Hub Hyd',
    dateLine: '14 December, 2026 · 4:00 PM – 9:00 PM',
    venue: 'T-Hub Amphi Theater, Hyderabad',
    organizer: 'T-Hub',
    pricePaise: 19250,
    about: 'Join founders, robotics builders, and investors for live demos and pitch showcases.',
  ),
  EventPreviewItem(
    id: 'ev-2',
    dayLabel: '8',
    monthLabel: 'JULY',
    title: 'Healthcare & DeepTech Founders Meet',
    dateLine: '8 July, 2026 · 10:00 AM – 2:00 PM',
    venue: 'Bengaluru Innovation Center',
    organizer: 'SprintX Community',
    pricePaise: 0,
    about: 'Networking, mentor clinics, and early-stage startup showcases.',
  ),
];

/// Screen IDs: `EVT-MOB-001`, `PAY-MOB-001`, `TKT-MOB-001` (`Pro Max - 27, 32, 34..39`).
class EventsTabView extends StatelessWidget {
  const EventsTabView({super.key, this.query = ''});

  final String query;

  @override
  Widget build(BuildContext context) {
    final q = query.trim().toLowerCase();
    final filtered = kPreviewEvents
        .where(
          (e) =>
              q.isEmpty ||
              e.title.toLowerCase().contains(q) ||
              e.venue.toLowerCase().contains(q),
        )
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Upcoming Events',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),
        ...filtered.map(
          (ev) => Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () => showEventDetailSheet(context, ev),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Container(
                      width: 54,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFE4E6),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        children: [
                          Text(
                            ev.dayLabel,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 17,
                              color: Color(0xFFBE123C),
                            ),
                          ),
                          Text(
                            ev.monthLabel,
                            style: const TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFFBE123C),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            ev.title,
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                          ),
                          const SizedBox(height: 3),
                          Row(
                            children: [
                              const Icon(Icons.location_on_outlined,
                                  size: 13, color: AppColors.textSecondary),
                              const SizedBox(width: 3),
                              Expanded(
                                child: Text(
                                  ev.venue,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: AppColors.lavenderWash,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        ev.formattedPrice,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: _kEventBlue,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFCFFAFE), Color(0xFFEDE9FE)],
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Invite your friends',
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                    ),
                    Text(
                      'Share SprintX ecosystem events with your network.',
                      style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _kEventBlue,
                  minimumSize: const Size(86, 36),
                ),
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Event invite link copied.')),
                  );
                },
                child: const Text('INVITE', style: TextStyle(fontSize: 12)),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

Future<void> showEventDetailSheet(BuildContext context, EventPreviewItem event) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 110,
            width: double.infinity,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: const LinearGradient(
                colors: [Color(0xFF0F172A), _kEventBlue],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            padding: const EdgeInsets.all(16),
            child: Align(
              alignment: Alignment.bottomLeft,
              child: Text(
                event.title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const Icon(Icons.calendar_today_outlined, size: 16, color: _kEventBlue),
              const SizedBox(width: 8),
              Expanded(child: Text(event.dateLine)),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.location_on_outlined, size: 16, color: _kEventBlue),
              const SizedBox(width: 8),
              Expanded(child: Text(event.venue)),
            ],
          ),
          const SizedBox(height: 12),
          Text('About Event', style: Theme.of(ctx).textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(event.about, style: const TextStyle(color: AppColors.textSecondary, height: 1.45)),
          const SizedBox(height: 20),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: _kEventBlue),
            onPressed: () {
              Navigator.of(ctx).pop();
              showRazorpayCheckoutSheet(context, event);
            },
            child: Text('BUY TICKET · ${event.formattedPrice}'),
          ),
        ],
      ),
    ),
  );
}

/// Checkout flow matching SprintX security rules: delegates card/UPI capture to Razorpay SDK
/// (NEVER collects raw card numbers or CVV inside SprintX form fields).
Future<void> showRazorpayCheckoutSheet(BuildContext context, EventPreviewItem event) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Checkout via Razorpay',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Text(
            event.pricePaise == 0
                ? 'Free registration — instant opaque QR ticket issued by backend.'
                : 'Cards, UPI (PhonePe / GPay / Paytm), and Net Banking are handled securely '
                    'inside Razorpay Checkout. SprintX never stores card numbers or CVV.',
            style: const TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.45),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Total Payment', style: TextStyle(fontWeight: FontWeight.w700)),
              Text(
                event.formattedPrice,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
            ],
          ),
          const SizedBox(height: 18),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: _kEventBlue),
            onPressed: () {
              Navigator.of(ctx).pop();
              showTicketConfirmationSheet(context, event);
            },
            child: Text(event.pricePaise == 0 ? 'Confirm Free Ticket' : 'Confirm Preview Booking'),
          ),
        ],
      ),
    ),
  );
}

Future<void> showTicketConfirmationSheet(BuildContext context, EventPreviewItem event) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
        children: [
          const CircleAvatar(
            radius: 30,
            backgroundColor: _kConfirmGreen,
            child: Icon(Icons.check_rounded, color: Colors.white, size: 36),
          ),
          const SizedBox(height: 14),
          const Text(
            'Your Booking is confirmed',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            event.title,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.border),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Column(
              children: [
                Icon(Icons.qr_code_2_rounded, size: 96, color: AppColors.textPrimary),
                SizedBox(height: 6),
                Text(
                  'Opaque token: spx_tkt_preview_only',
                  style: TextStyle(fontSize: 11, fontFamily: 'monospace'),
                ),
                Text(
                  'Zero PII or payment info inside QR payload',
                  style: TextStyle(fontSize: 10.5, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: _kEventBlue),
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Done'),
          ),
        ],
      ),
      ),
    ),
  );
}
