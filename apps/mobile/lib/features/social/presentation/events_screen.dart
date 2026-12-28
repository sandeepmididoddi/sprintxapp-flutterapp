import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/glass_widgets.dart';
import '../../../core/widgets/glass_module_header.dart';
import '../../events/presentation/events_tab_view.dart';
import '../../../core/widgets/sprintx_alert_toast.dart';

/// Separate dedicated Events screen opened from the Home `Events` tile.
class EventsScreen extends StatefulWidget {
  const EventsScreen({super.key});

  @override
  State<EventsScreen> createState() => _EventsScreenState();
}

class _EventsScreenState extends State<EventsScreen> {
  String _query = '';
  String _selectedFilter = 'All';
  String _sortMode = 'Upcoming';

  static const List<GlassFilterOption> _filters = [
    GlassFilterOption(value: 'All', icon: Icons.grid_view_rounded),
    GlassFilterOption(value: 'Free', icon: Icons.card_giftcard_rounded),
    GlassFilterOption(value: 'Paid', icon: Icons.confirmation_number_rounded),
    GlassFilterOption(value: 'Hyderabad', icon: Icons.location_on_rounded),
    GlassFilterOption(value: 'Bengaluru', icon: Icons.location_city_rounded),
  ];

  void _openEventsMenu() {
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
              subtitle: 'QR passes & registered event history',
              onTap: () => showDialog<void>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('My Tickets & Passes'),
                  content: const Text(
                    'Booked QR passes appear right after checkout.\n'
                    'Tap any event card below to reserve a Free or Paid seat!',
                  ),
                  actions: [
                    TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Got it')),
                  ],
                ),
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
              onTap: () => showDialog<void>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Refund & Entry Policy'),
                  content: const Text(
                    '• Present your SprintX QR pass at the venue check-in desk.\n'
                    '• Paid event cancellations >24h before start qualify for full refund.\n'
                    '• Free RSVPs can be cancelled anytime to release your seat.',
                  ),
                  actions: [
                    TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Got it')),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  void _openSortDialog() {
    const modes = ['Upcoming', 'Free First', 'Paid First'];
    showDialog<void>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Sort Events'),
        children: modes
            .map(
              (m) => SimpleDialogOption(
                onPressed: () {
                  setState(() => _sortMode = m);
                  Navigator.of(ctx).pop();
                },
                child: Row(
                  children: [
                    Icon(
                      _sortMode == m
                          ? Icons.radio_button_checked_rounded
                          : Icons.radio_button_off_rounded,
                      size: 19,
                      color: const Color(0xFF7C3AED),
                    ),
                    const SizedBox(width: 10),
                    Text(m),
                  ],
                ),
              ),
            )
            .toList(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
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
                    EventsTabView(
                      query: _query,
                      filter: _selectedFilter,
                      sortMode: _sortMode,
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
