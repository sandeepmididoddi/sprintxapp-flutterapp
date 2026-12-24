import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Optional, non-critical-path AI Pitch Assistant backed by `services/ai`.
/// Falls back cleanly to a local draft if the AI service is unavailable or offline.
Future<void> showAiPitchSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => const _AiPitchSheet(),
  );
}

class _AiPitchSheet extends StatefulWidget {
  const _AiPitchSheet();

  @override
  State<_AiPitchSheet> createState() => _AiPitchSheetState();
}

class _AiPitchSheetState extends State<_AiPitchSheet> {
  final _nameCtrl = TextEditingController();
  final _problemCtrl = TextEditingController();
  final _solutionCtrl = TextEditingController();
  String _stage = 'IDEATION';
  bool _loading = false;
  String? _draft;
  List<String> _tips = const [];
  String? _provider;
  String? _error;

  static const _aiBaseUrl = String.fromEnvironment(
    'AI_BASE_URL',
    defaultValue: 'http://127.0.0.1:8003/api/v1',
  );

  @override
  void dispose() {
    _nameCtrl.dispose();
    _problemCtrl.dispose();
    _solutionCtrl.dispose();
    super.dispose();
  }

  Future<void> _generate() async {
    final name = _nameCtrl.text.trim();
    final problem = _problemCtrl.text.trim();
    final solution = _solutionCtrl.text.trim();
    if (name.length < 2 || problem.length < 5 || solution.length < 5) {
      setState(() => _error = 'Enter your startup name, problem, and solution first.');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final dio = Dio(
        BaseOptions(
          baseUrl: _aiBaseUrl,
          connectTimeout: const Duration(seconds: 4),
          receiveTimeout: const Duration(seconds: 6),
        ),
      );
      final resp = await dio.post<Map<String, dynamic>>(
        '/ai/pitch-draft',
        data: {
          'startup_name': name,
          'problem': problem,
          'solution': solution,
          'stage': _stage,
        },
      );
      final data = resp.data ?? const {};
      if (!mounted) return;
      setState(() {
        _draft = data['pitch_blurb'] as String? ?? '';
        _tips = ((data['suggestions'] as List<dynamic>?) ?? const [])
            .map((e) => e.toString())
            .toList();
        _provider = data['provider'] as String? ?? 'sprintx-ai';
        _loading = false;
      });
    } on Exception {
      // Non-critical path: graceful local fallback when services/ai is offline.
      if (!mounted) return;
      setState(() {
        _draft = '$name is solving a clear $_stage-stage gap: $problem. '
            'With $solution, the team helps customers move faster with measurable value.';
        _tips = const [
          'Add 1 concrete metric (users, pilots, or revenue)',
          'Clarify your next milestone for investors',
        ];
        _provider = 'offline_fallback';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + bottomInset),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.auto_awesome_rounded, color: primary),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'AI Pitch Assistant',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            Text(
              'Draft a concise investor pitch blurb. PII like emails and phone numbers are scrubbed automatically.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _nameCtrl,
              decoration: const InputDecoration(labelText: 'Startup Name'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _problemCtrl,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Problem you solve'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _solutionCtrl,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Your solution'),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: _stage,
              decoration: const InputDecoration(labelText: 'Stage'),
              items: const ['IDEATION', 'MVP', 'PRE-SEED', 'SEED', 'GROWTH']
                  .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                  .toList(),
              onChanged: (v) => setState(() => _stage = v ?? 'IDEATION'),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ],
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: primary),
                onPressed: _loading ? null : _generate,
                icon: _loading
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.auto_awesome_rounded, size: 18),
                label: Text(_loading ? 'Drafting...' : 'Draft Pitch'),
              ),
            ),
            if (_draft != null) ...[
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: primary.withValues(alpha: 0.25)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'Draft (${_provider ?? 'ai'})',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: primary,
                          ),
                        ),
                        const Spacer(),
                        IconButton(
                          tooltip: 'Copy draft',
                          visualDensity: VisualDensity.compact,
                          onPressed: () {
                            Clipboard.setData(ClipboardData(text: _draft!));
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Pitch draft copied')),
                            );
                          },
                          icon: const Icon(Icons.copy_rounded, size: 16),
                        ),
                      ],
                    ),
                    Text(_draft!, style: const TextStyle(height: 1.45)),
                    if (_tips.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      for (final tip in _tips)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 3),
                          child: Text(
                            '• $tip',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
