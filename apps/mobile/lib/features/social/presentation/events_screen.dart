import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/glass_widgets.dart';
import '../../../core/widgets/glass_dialogs.dart';
import '../../../core/widgets/glass_module_header.dart';
import '../../../core/widgets/sprintx_policies.dart';
import '../../events/domain/events_models.dart';
import '../../events/presentation/events_tab_view.dart';
import '../../events/presentation/my_tickets_screen.dart';
import '../../events/presentation/widgets/events_calendar_section.dart';
import '../../../core/widgets/sprintx_alert_toast.dart';

/// Separate dedicated Events screen opened from the Home `Events` tile.
class EventsScreen extends ConsumerStatefulWidget {
  const EventsScreen({super.key});

  @override
  ConsumerState<EventsScreen> createState() => _EventsScreenState();
}

class _EventsScreenState extends ConsumerState<EventsScreen> {
  String _query = '';
  String _selectedFilter = 'All';
  String _sortMode = 'Upcoming';
  DateTime? _selectedDate;

  static const List<GlassFilterOption> _filters = [
    GlassFilterOption(value: 'All', icon: Icons.grid_view_rounded),
    GlassFilterOption(value: 'Free', icon: Icons.card_giftcard_rounded),
    GlassFilterOption(value: 'Paid', icon: Icons.confirmation_number_rounded),
    GlassFilterOption(value: 'Hyderabad', icon: Icons.location_on_rounded),
    GlassFilterOption(value: 'Bengaluru', icon: Icons.location_city_rounded),
    GlassFilterOption(value: 'Chennai', icon: Icons.apartment_rounded),
  ];

  void _openEventsMenu() {
    final ticketCount = ref.read(eventsProvider).tickets.length;
    showGlassMenuSheet(
      context,
      title: 'Events Menu',
      sections: [
        GlassMenuSection(
          label: 'My Events',
          items: [
            GlassMenuItem(
              icon: Icons.confirmation_number_rounded,
              iconColor: const Color(0xFF10B981),
              title: 'My Tickets & Passes',
              subtitle: ticketCount == 0
                  ? 'No QR passes yet — book an event below'
                  : '$ticketCount QR pass(es) · Tap to scan',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const MyTicketsScreen()),
              ),
            ),
            GlassMenuItem(
              icon: Icons.card_giftcard_rounded,
              iconColor: const Color(0xFFEC4899),
              title: 'Free Events Only',
              subtitle: _selectedFilter == 'Free'
                  ? 'Showing free meets — tap to show all'
                  : 'Quick-filter zero-fee founder events',
              trailing: _selectedFilter == 'Free'
                  ? const Icon(Icons.check_circle_rounded, color: Color(0xFFEC4899), size: 20)
                  : null,
              onTap: () => setState(
                () => _selectedFilter = _selectedFilter == 'Free' ? 'All' : 'Free',
              ),
            ),
          ],
        ),
        GlassMenuSection(
          label: 'Discovery',
          items: [
            GlassMenuItem(
              icon: Icons.sort_rounded,
              iconColor: const Color(0xFF7C3AED),
              title: 'Sort Events',
              subtitle: 'Current: $_sortMode',
              onTap: _openSortDialog,
            ),
            GlassMenuItem(
              icon: Icons.share_rounded,
              iconColor: const Color(0xFF0EA5E9),
              title: 'Invite Friends',
              subtitle: 'Copy SprintX Events invite link',
              onTap: () {
                Clipboard.setData(
                  const ClipboardData(text: 'Join me on SprintX Events: https://sprintx.dev/events'),
                );
                showSprintXSnack(context, 'Events invite link copied!');
              },
            ),
            GlassMenuItem(
              icon: Icons.restart_alt_rounded,
              iconColor: const Color(0xFFF59E0B),
              title: 'Reset Filters',
              subtitle: 'Show all upcoming events',
              onTap: () => setState(() {
                _selectedFilter = 'All';
                _query = '';
                _sortMode = 'Upcoming';
              }),
            ),
          ],
        ),
        GlassMenuSection(
          label: 'Info',
          items: [
            GlassMenuItem(
              icon: Icons.shield_outlined,
              iconColor: const Color(0xFF64748B),
              title: 'Refund & Entry Policy',
              subtitle: 'QR check-in & cancellation rules',
              onTap: () => SprintXPolicies.showEventGuidelines(context),
            ),
          ],
        ),
      ],
    );
  }

  void _openSortDialog() {
    showGlassSortDialog(
      context,
      title: 'Sort Events',
      options: const ['Upcoming', 'Free First', 'Paid First'],
      selected: _sortMode,
      onSelected: (m) => setState(() => _sortMode = m),
    );
  }

  @override
  Widget build(BuildContext context) {
    final eventsState = ref.watch(eventsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      extendBodyBehindAppBar: true,
      body: MeshGradientBackdrop(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              GlassModuleHeader(
                title: 'Events',
                subtitle: 'Demo days, clinics & founder meets',
                filters: _filters,
                selectedFilter: _selectedFilter,
                onFilterChanged: (v) => setState(() => _selectedFilter = v),
                searchHint: 'Search startup events, demo days, workshops...',
                onQueryChanged: (v) => setState(() => _query = v),
                trailingAction: GlassMenuButton(onTap: _openEventsMenu),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                  children: [
                    if (eventsState.latestAlert != null)
                      GlassContainer(
                        margin: const EdgeInsets.only(bottom: 12),
                        borderRadius: 18,
                        blurSigma: 14,
                        tintColor: const Color(0xFFF59E0B).withValues(alpha: isDark ? 0.22 : 0.16),
                        borderColor: const Color(0xFFF59E0B).withValues(alpha: 0.50),
                        boxShadow: const [],
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        child: Row(
                          children: [
                            const Icon(Icons.notifications_active_rounded,
                                color: Color(0xFFF59E0B), size: 18),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                eventsState.latestAlert!,
                                style: TextStyle(
                                  fontSize: 11.8,
                                  fontWeight: FontWeight.w700,
                                  color: isDark ? Colors.white : const Color(0xFF0F172A),
                                ),
                              ),
                            ),
                            InkWell(
                              onTap: () => ref.read(eventsProvider.notifier).clearAlert(),
                              child: Icon(
                                Icons.close_rounded,
                                size: 17,
                                color: isDark ? Colors.white70 : Colors.black54,
                              ),
                            ),
                          ],
                        ),
                      ),
                    // Dynamic Week Strip + Expandable Full Month Calendar (below search/filter, above cards!)
                    EventsCalendarSection(
                      events: eventsState.events,
                      tickets: eventsState.tickets,
                      selectedDate: _selectedDate,
                      onSelectDate: (d) => setState(() => _selectedDate = d),
                    ),
                    EventsTabView(
                      query: _query,
                      filter: _selectedFilter,
                      sortMode: _sortMode,
                      selectedDate: _selectedDate,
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
