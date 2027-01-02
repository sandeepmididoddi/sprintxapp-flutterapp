import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/dio_provider.dart';
import '../../../core/theme/glass_widgets.dart';

/// Unlocked automatically once Admin approves a mentor's KYC application.
/// Lets the verified mentor complete & publish their public profile (`LIVE`).
class MentorProfileSetupScreen extends ConsumerStatefulWidget {
  const MentorProfileSetupScreen({
    super.key,
    required this.application,
  });

  final Map<String, dynamic> application;

  @override
  ConsumerState<MentorProfileSetupScreen> createState() =>
      _MentorProfileSetupScreenState();
}

class _MentorProfileSetupScreenState
    extends ConsumerState<MentorProfileSetupScreen> {
  static const _specialtyChoices = <String>[
    'Pitch Deck',
    'Fundraising',
    'AI / ML',
    'GTM & Growth',
    'SaaS',
    'Product Strategy',
    'EV / Hardware',
    'FinTech',
  ];

  static const _dayChoices = <String>['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const _slotChoices = <String>[
    '09:00 AM',
    '10:00 AM',
    '11:30 AM',
    '02:00 PM',
    '03:00 PM',
    '04:30 PM',
    '05:30 PM',
    '07:00 PM',
  ];

  final _taglineCtrl = TextEditingController();
  final _bioCtrl = TextEditingController();
  final _hourlyCtrl = TextEditingController();
  final _dailyCtrl = TextEditingController();
  final _availabilityCtrl = TextEditingController();
  final Set<String> _specialties = {};
  final Set<String> _tools = {'google_meet', 'google_calendar'};
  final Set<String> _availableDays = {'Mon', 'Tue', 'Wed', 'Thu', 'Fri'};
  final Set<String> _hourlySlots = {'10:00 AM', '11:30 AM', '03:00 PM', '05:30 PM'};
  bool _fullDayEnabled = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final app = widget.application;
    _taglineCtrl.text = (app['tagline'] ?? '').toString();
    _bioCtrl.text = (app['bio'] ?? '').toString();
    _hourlyCtrl.text = (app['hourly_inr'] ?? 1000).toString();
    _dailyCtrl.text = (app['daily_inr'] ?? 3000).toString();
    _availabilityCtrl.text = 'Available this week';
    final specs = app['specialties'];
    if (specs is List) {
      _specialties.addAll(specs.map((e) => e.toString()));
    }
    if (_specialties.isEmpty) _specialties.add('Pitch Deck');
    _loadExistingSlotConfig();
  }

  Future<void> _loadExistingSlotConfig() async {
    final key = (widget.application['approved_mentor_id'] ??
            widget.application['reference_code'] ??
            '')
        .toString();
    if (key.isEmpty) return;
    try {
      final resp = await ref
          .read(dioProvider)
          .get<Map<String, dynamic>>('/mentors/$key/slots-config');
      final cfg = resp.data?['config'];
      if (cfg is Map<String, dynamic> && mounted) {
        final days = (cfg['available_days'] as List?)?.map((e) => e.toString()).toList();
        final slots = (cfg['hourly_slots'] as List?)?.map((e) => e.toString()).toList();
        setState(() {
          if (days != null && days.isNotEmpty) {
            _availableDays
              ..clear()
              ..addAll(days);
          }
          if (slots != null && slots.isNotEmpty) {
            _hourlySlots
              ..clear()
              ..addAll(slots);
          }
          _fullDayEnabled = cfg['full_day_enabled'] as bool? ?? true;
        });
      }
    } catch (_) {
      // Safe offline fallback
    }
  }

  @override
  void dispose() {
    _taglineCtrl.dispose();
    _bioCtrl.dispose();
    _hourlyCtrl.dispose();
    _dailyCtrl.dispose();
    _availabilityCtrl.dispose();
    super.dispose();
  }

  Future<void> _publish() async {
    final tagline = _taglineCtrl.text.trim();
    final bio = _bioCtrl.text.trim();
    final hourly = int.tryParse(_hourlyCtrl.text.trim());
    final daily = int.tryParse(_dailyCtrl.text.trim());

    if (tagline.length < 4) {
      setState(() => _error = 'Add a short tagline (min 4 characters).');
      return;
    }
    if (bio.length < 10) {
      setState(() => _error = 'Add a helpful mentor bio (min 10 characters).');
      return;
    }
    if (hourly == null || daily == null) {
      setState(() => _error = 'Enter valid hourly & full-day rates in ₹.');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      final dio = ref.read(dioProvider);
      final resp = await dio.patch<Map<String, dynamic>>(
        '/mentors/profile/setup',
        data: {
          'reference_code': widget.application['reference_code'],
          'tagline': tagline,
          'bio': bio,
          'specialties': _specialties.toList(),
          'tools_badges': _tools.toList(),
          'hourly_rate_inr': hourly,
          'daily_rate_inr': daily,
          'availability_label': _availabilityCtrl.text.trim(),
        },
      );
      final mentorKey = (widget.application['approved_mentor_id'] ??
              widget.application['reference_code'] ??
              '')
          .toString();
      if (mentorKey.isNotEmpty) {
        await dio.patch<Map<String, dynamic>>(
          '/mentors/$mentorKey/slots-config',
          data: {
            'available_days': _availableDays.toList(),
            'hourly_slots': _hourlySlots.toList(),
            'full_day_enabled': _fullDayEnabled,
          },
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop(resp.data?['application']);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Could not publish mentor profile. Check Core API (:8000).';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final titleColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final subColor = isDark ? Colors.white.withValues(alpha: 0.72) : const Color(0xFF475569);
    final refCode = (widget.application['reference_code'] ?? '').toString();

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: SprintXGlassColors.opaqueCanvas(Theme.of(context).brightness),
      body: MeshGradientBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                child: Row(
                  children: [
                    GlassContainer(
                      borderRadius: 22,
                      blurSigma: 22,
                      boxShadow: const [],
                      tintColor: isDark
                          ? Colors.white.withValues(alpha: 0.08)
                          : Colors.white.withValues(alpha: 0.34),
                      borderColor: isDark
                          ? Colors.white.withValues(alpha: 0.30)
                          : Colors.white.withValues(alpha: 0.85),
                      child: SizedBox(
                        width: 42,
                        height: 42,
                        child: BackButton(color: titleColor),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: GlassContainer(
                        borderRadius: 22,
                        blurSigma: 22,
                        boxShadow: const [],
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        tintColor: isDark
                            ? Colors.white.withValues(alpha: 0.08)
                            : Colors.white.withValues(alpha: 0.34),
                        borderColor: const Color(0xFF10B981).withValues(alpha: 0.55),
                        child: Text(
                          'Complete Mentor Profile',
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                            color: titleColor,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  child: GlassContainer(
                    borderRadius: 26,
                    blurSigma: 24,
                    boxShadow: const [],
                    padding: const EdgeInsets.all(18),
                    tintColor: isDark
                        ? const Color(0xFF0B0B16).withValues(alpha: 0.48)
                        : Colors.white.withValues(alpha: 0.52),
                    borderColor: isDark
                        ? Colors.white.withValues(alpha: 0.34)
                        : Colors.white.withValues(alpha: 0.90),
                    child: Material(
                      type: MaterialType.transparency,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.verified_rounded, color: Color(0xFF10B981), size: 22),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Verified ($refCode) — Go Live!',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    color: titleColor,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Your KYC passed! Update your public mentor details & publish live to the Verified Mentors marketplace.',
                            style: TextStyle(fontSize: 12, color: subColor),
                          ),
                          const SizedBox(height: 14),
                          TextField(
                            controller: _taglineCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Public Tagline *',
                              prefixIcon: Icon(Icons.auto_awesome_outlined),
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: _bioCtrl,
                            maxLines: 3,
                            decoration: const InputDecoration(
                              labelText: 'Mentorship Bio *',
                              alignLabelWithHint: true,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _hourlyCtrl,
                                  keyboardType: TextInputType.number,
                                  decoration: const InputDecoration(
                                    labelText: 'Hourly (₹/hr) *',
                                    prefixText: '₹ ',
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TextField(
                                  controller: _dailyCtrl,
                                  keyboardType: TextInputType.number,
                                  decoration: const InputDecoration(
                                    labelText: 'Full-Day (₹/day) *',
                                    prefixText: '₹ ',
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: _availabilityCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Availability Label',
                              prefixIcon: Icon(Icons.schedule_rounded),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text('Specialties',
                              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: titleColor)),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: _specialtyChoices.map((s) {
                              final selected = _specialties.contains(s);
                              return FilterChip(
                                label: Text(s, style: const TextStyle(fontSize: 12)),
                                selected: selected,
                                onSelected: (v) {
                                  setState(() {
                                    if (v) {
                                      _specialties.add(s);
                                    } else {
                                      _specialties.remove(s);
                                    }
                                  });
                                },
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 12),
                          Text('Connected Session Tools',
                              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: titleColor)),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 8,
                            children: [
                              for (final tool in const [
                                (id: 'google_meet', label: 'Google Meet'),
                                (id: 'google_calendar', label: 'Calendar'),
                                (id: 'notion', label: 'Notion'),
                              ])
                                FilterChip(
                                  label: Text(tool.label, style: const TextStyle(fontSize: 12)),
                                  selected: _tools.contains(tool.id),
                                  onSelected: (v) {
                                    setState(() {
                                      if (v) {
                                        _tools.add(tool.id);
                                      } else {
                                        _tools.remove(tool.id);
                                      }
                                    });
                                  },
                                ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text('Weekly Available Days',
                              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: titleColor)),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: _dayChoices.map((d) {
                              final active = _availableDays.contains(d);
                              return FilterChip(
                                label: Text(d, style: const TextStyle(fontSize: 11.5)),
                                selected: active,
                                onSelected: (v) => setState(() {
                                  if (v) {
                                    _availableDays.add(d);
                                  } else if (_availableDays.length > 1) {
                                    _availableDays.remove(d);
                                  }
                                }),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 12),
                          Text('Hourly Slots (Open / Block)',
                              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: titleColor)),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: _slotChoices.map((slot) {
                              final active = _hourlySlots.contains(slot);
                              return FilterChip(
                                label: Text(slot, style: const TextStyle(fontSize: 11.5)),
                                selected: active,
                                onSelected: (v) => setState(() {
                                  if (v) {
                                    _hourlySlots.add(slot);
                                  } else if (_hourlySlots.length > 1) {
                                    _hourlySlots.remove(slot);
                                  }
                                }),
                              );
                            }).toList(),
                          ),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              'Allow Full-Day Mentorship Bookings',
                              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: titleColor),
                            ),
                            value: _fullDayEnabled,
                            onChanged: (v) => setState(() => _fullDayEnabled = v),
                          ),
                          if (_error != null) ...[
                            const SizedBox(height: 10),
                            Text(
                              _error!,
                              style: const TextStyle(
                                color: Color(0xFFDC2626),
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
                child: SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _saving ? null : _publish,
                    child: _saving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Publish Mentor Profile Live'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
