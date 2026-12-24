import 'package:flutter/material.dart';

import '../../../core/theme/glass_widgets.dart';
import '../../events/presentation/events_tab_view.dart';

/// Separate dedicated Events screen opened from the Home `Events` tile.
class EventsScreen extends StatefulWidget {
  const EventsScreen({super.key});

  @override
  State<EventsScreen> createState() => _EventsScreenState();
}

class _EventsScreenState extends State<EventsScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Events')),
      body: MeshGradientBackdrop(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
          children: [
            TextField(
              onChanged: (v) => setState(() => _query = v),
              decoration: const InputDecoration(
                hintText: 'Search startup events, demo days, workshops...',
                prefixIcon: Icon(Icons.search_rounded),
              ),
            ),
            const SizedBox(height: 14),
            EventsTabView(query: _query),
          ],
        ),
      ),
    );
  }
}
