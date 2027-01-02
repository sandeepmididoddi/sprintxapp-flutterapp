import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/dio_provider.dart';
import '../../../core/theme/glass_widgets.dart';

/// Full-screen Pure Liquid Glass 4-step **Become a Verified Mentor** wizard:
/// 1. Identity & Contact
/// 2. Expertise & Proposed INR Rates
/// 3. Govt ID & Education Background Verification (KYC)
/// 4. Review & Submit -> Triggers dual emails + Admin Approvals live queue
class BecomeMentorWizardScreen extends ConsumerStatefulWidget {
  const BecomeMentorWizardScreen({
    super.key,
    this.existingApplication,
  });

  /// Pre-fills the wizard when resubmitting after `CHANGES_REQUESTED`.
  final Map<String, dynamic>? existingApplication;

  @override
  ConsumerState<BecomeMentorWizardScreen> createState() =>
      _BecomeMentorWizardScreenState();
}

class _PickedKycFile {
  const _PickedKycFile({
    required this.filename,
    required this.base64Data,
    required this.sizeLabel,
  });

  final String filename;
  final String base64Data;
  final String sizeLabel;

  Map<String, dynamic> toJson() => {
        'filename': filename,
        'content_base64': base64Data,
      };
}

class _BecomeMentorWizardScreenState
    extends ConsumerState<BecomeMentorWizardScreen> {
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

  static const _idTypes = <({String value, String label})>[
    (value: 'AADHAAR', label: 'Aadhaar (Last 4 digits)'),
    (value: 'PAN', label: 'PAN Card'),
    (value: 'PASSPORT', label: 'Passport'),
    (value: 'DRIVING_LICENSE', label: 'Driving License'),
  ];

  int _step = 0;
  bool _submitting = false;
  bool _consentAccepted = false;
  String? _error;
  Map<String, dynamic>? _submittedApp;

  // Step 1
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _cityCtrl = TextEditingController(text: 'Hyderabad');
  final _linkedinCtrl = TextEditingController();

  // Step 2
  final _roleCtrl = TextEditingController();
  final _expCtrl = TextEditingController(text: '5');
  final _taglineCtrl = TextEditingController();
  final _bioCtrl = TextEditingController();
  final _hourlyCtrl = TextEditingController(text: '1000');
  final _dailyCtrl = TextEditingController(text: '3000');
  final Set<String> _selectedSpecialties = {'Pitch Deck', 'GTM & Growth'};

  // Step 3
  String _govtIdType = 'AADHAAR';
  final _govtIdCtrl = TextEditingController();
  _PickedKycFile? _govtIdFile;
  final _degreeCtrl = TextEditingController();
  final _institutionCtrl = TextEditingController();
  final _gradYearCtrl = TextEditingController(text: '2019');
  _PickedKycFile? _eduFile;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingApplication;
    if (existing != null) {
      _nameCtrl.text = (existing['full_name'] ?? existing['name'] ?? '').toString();
      _emailCtrl.text = (existing['email'] ?? '').toString();
      _phoneCtrl.text = (existing['phone'] ?? '').toString();
      _cityCtrl.text = (existing['city'] ?? 'Hyderabad').toString();
      _linkedinCtrl.text = (existing['linkedin_url'] ?? '').toString();
      _roleCtrl.text = (existing['company_role'] ?? existing['company'] ?? '').toString();
      _expCtrl.text = (existing['experience_years'] ?? '5').toString();
      _taglineCtrl.text = (existing['tagline'] ?? '').toString();
      _bioCtrl.text = (existing['bio'] ?? '').toString();
      _hourlyCtrl.text = (existing['hourly_inr'] ?? '1000').toString();
      _dailyCtrl.text = (existing['daily_inr'] ?? '3000').toString();
      _govtIdType = (existing['govt_id_type'] ?? 'AADHAAR').toString();
      _degreeCtrl.text = (existing['education_degree'] ?? '').toString();
      _institutionCtrl.text = (existing['education_institution'] ?? '').toString();
      _gradYearCtrl.text = (existing['education_year'] ?? '2019').toString();
      final specs = existing['specialties'];
      if (specs is List && specs.isNotEmpty) {
        _selectedSpecialties
          ..clear()
          ..addAll(specs.map((e) => e.toString()));
      }
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _cityCtrl.dispose();
    _linkedinCtrl.dispose();
    _roleCtrl.dispose();
    _expCtrl.dispose();
    _taglineCtrl.dispose();
    _bioCtrl.dispose();
    _hourlyCtrl.dispose();
    _dailyCtrl.dispose();
    _govtIdCtrl.dispose();
    _degreeCtrl.dispose();
    _institutionCtrl.dispose();
    _gradYearCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickFile({required bool isGovtId}) async {
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['jpg', 'jpeg', 'png', 'pdf'],
      );
      if (files.isEmpty || !mounted) return;
      final file = files.first;
      final bytes = await file.readAsBytes();
      if (bytes.isEmpty) {
        setState(() => _error = 'Selected file is empty.');
        return;
      }
      if (bytes.length > 5 * 1024 * 1024) {
        setState(() => _error = 'File exceeds 5 MB limit.');
        return;
      }
      final kb = (bytes.length / 1024).toStringAsFixed(1);
      final picked = _PickedKycFile(
        filename: file.name,
        base64Data: base64Encode(bytes),
        sizeLabel: '$kb KB',
      );
      setState(() {
        _error = null;
        if (isGovtId) {
          _govtIdFile = picked;
        } else {
          _eduFile = picked;
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'Could not open file picker on this device.');
    }
  }

  bool _validateStep(int step) {
    if (step == 0) {
      if (_nameCtrl.text.trim().length < 2) {
        _error = 'Enter your full name.';
        return false;
      }
      if (!_emailCtrl.text.trim().contains('@')) {
        _error = 'Enter a valid email address (for confirmation & approval mail).';
        return false;
      }
      if (_phoneCtrl.text.trim().length < 8) {
        _error = 'Enter a valid mobile number.';
        return false;
      }
      if (_cityCtrl.text.trim().length < 2) {
        _error = 'Enter your city.';
        return false;
      }
    } else if (step == 1) {
      if (_roleCtrl.text.trim().length < 2) {
        _error = 'Enter your current role & company.';
        return false;
      }
      if (int.tryParse(_hourlyCtrl.text.trim()) == null) {
        _error = 'Enter a valid hourly rate in ₹.';
        return false;
      }
      if (int.tryParse(_dailyCtrl.text.trim()) == null) {
        _error = 'Enter a valid full-day rate in ₹.';
        return false;
      }
    } else if (step == 2) {
      if (_govtIdCtrl.text.trim().length < 4) {
        _error = 'Enter at least the last 4 digits/chars of your Govt ID.';
        return false;
      }
      if (_degreeCtrl.text.trim().length < 2 || _institutionCtrl.text.trim().length < 2) {
        _error = 'Enter your highest degree and institution.';
        return false;
      }
      if (!_consentAccepted) {
        _error = 'Please confirm KYC verification consent.';
        return false;
      }
    }
    _error = null;
    return true;
  }

  void _nextStep() {
    setState(() {
      if (_validateStep(_step) && _step < 3) {
        _step++;
      }
    });
  }

  Future<void> _submit() async {
    for (var s = 0; s < 3; s++) {
      if (!_validateStep(s)) {
        setState(() => _step = s);
        return;
      }
    }

    setState(() {
      _submitting = true;
      _error = null;
    });

    final payload = <String, dynamic>{
      'full_name': _nameCtrl.text.trim(),
      'email': _emailCtrl.text.trim(),
      'phone': _phoneCtrl.text.trim(),
      'city': _cityCtrl.text.trim(),
      'linkedin_url': _linkedinCtrl.text.trim(),
      'company_role': _roleCtrl.text.trim(),
      'experience_years': int.tryParse(_expCtrl.text.trim()) ?? 1,
      'tagline': _taglineCtrl.text.trim(),
      'bio': _bioCtrl.text.trim(),
      'specialties': _selectedSpecialties.toList(),
      'hourly_rate_inr': int.tryParse(_hourlyCtrl.text.trim()) ?? 1000,
      'daily_rate_inr': int.tryParse(_dailyCtrl.text.trim()) ?? 3000,
      'govt_id_type': _govtIdType,
      'govt_id_number': _govtIdCtrl.text.trim(),
      if (_govtIdFile != null) 'govt_id_doc': _govtIdFile!.toJson(),
      'education_degree': _degreeCtrl.text.trim(),
      'education_institution': _institutionCtrl.text.trim(),
      'education_year': _gradYearCtrl.text.trim(),
      if (_eduFile != null) 'education_doc': _eduFile!.toJson(),
    };

    try {
      final dio = ref.read(dioProvider);
      final existingId = widget.existingApplication?['id']?.toString();
      final isResubmit = existingId != null &&
          widget.existingApplication?['status'] == 'CHANGES_REQUESTED';

      final resp = isResubmit
          ? await dio.patch<Map<String, dynamic>>(
              '/mentors/applications/$existingId/resubmit',
              data: payload,
            )
          : await dio.post<Map<String, dynamic>>(
              '/mentors/applications',
              data: payload,
            );

      final app = resp.data?['application'] as Map<String, dynamic>?;
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _submittedApp = app ?? {'reference_code': 'MNT-2026', 'email': payload['email']};
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = 'Submission failed. Make sure Core API (:8000) is running.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final titleColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final subColor = isDark ? Colors.white.withValues(alpha: 0.72) : const Color(0xFF475569);

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: SprintXGlassColors.opaqueCanvas(Theme.of(context).brightness),
      body: MeshGradientBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              // Floating Pure Liquid Glass Header
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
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
                        borderColor: isDark
                            ? Colors.white.withValues(alpha: 0.30)
                            : Colors.white.withValues(alpha: 0.85),
                        child: Text(
                          _submittedApp != null
                              ? 'Application Submitted'
                              : 'Become a Verified Mentor',
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                            color: titleColor,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              if (_submittedApp != null)
                Expanded(
                  child: _buildSuccessView(context, titleColor, subColor, isDark),
                )
              else ...[
                // Step indicator bar
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                  child: Row(
                    children: List.generate(4, (i) {
                      final active = i <= _step;
                      return Expanded(
                        child: Container(
                          height: 4,
                          margin: EdgeInsets.only(right: i == 3 ? 0 : 6),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(4),
                            color: active
                                ? const Color(0xFF7C3AED)
                                : (isDark
                                    ? Colors.white.withValues(alpha: 0.16)
                                    : Colors.black.withValues(alpha: 0.10)),
                          ),
                        ),
                      );
                    }),
                  ),
                ),

                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 2, 16, 24),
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
                            if (_step == 0) _buildStep1(titleColor, subColor),
                            if (_step == 1) _buildStep2(titleColor, subColor),
                            if (_step == 2) _buildStep3(titleColor, subColor, isDark),
                            if (_step == 3) _buildStep4(titleColor, subColor, isDark),
                            if (_error != null) ...[
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFEF4444).withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  _error!,
                                  style: const TextStyle(
                                    color: Color(0xFFDC2626),
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                // Bottom navigation controls
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
                  child: Row(
                    children: [
                      if (_step > 0) ...[
                        SizedBox(
                          width: 100,
                          height: 50,
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(100, 50),
                            ),
                            onPressed: _submitting
                                ? null
                                : () => setState(() {
                                      _error = null;
                                      _step--;
                                    }),
                            child: const Text('Back'),
                          ),
                        ),
                        const SizedBox(width: 10),
                      ],
                      Expanded(
                        child: SizedBox(
                          height: 50,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              minimumSize: const Size(120, 50),
                            ),
                            onPressed: _submitting
                                ? null
                                : (_step < 3 ? _nextStep : _submit),
                            child: _submitting
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : Text(_step < 3 ? 'Continue →' : 'Submit for KYC Review'),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStep1(Color titleColor, Color subColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Step 1 · Identity & Contact',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: titleColor)),
        const SizedBox(height: 4),
        Text(
          'Confirmation & approval emails will be sent to this address.',
          style: TextStyle(fontSize: 12.5, color: subColor),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _nameCtrl,
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(
            labelText: 'Full Name (as per Govt ID) *',
            prefixIcon: Icon(Icons.person_outline_rounded),
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _emailCtrl,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(
            labelText: 'Email Address *',
            prefixIcon: Icon(Icons.mail_outline_rounded),
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _phoneCtrl,
          keyboardType: TextInputType.phone,
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(
            labelText: 'Mobile Number (+91) *',
            prefixIcon: Icon(Icons.phone_outlined),
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _cityCtrl,
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(
            labelText: 'City *',
            prefixIcon: Icon(Icons.location_on_outlined),
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _linkedinCtrl,
          keyboardType: TextInputType.url,
          decoration: const InputDecoration(
            labelText: 'LinkedIn / Portfolio URL (optional)',
            prefixIcon: Icon(Icons.link_rounded),
          ),
        ),
      ],
    );
  }

  Widget _buildStep2(Color titleColor, Color subColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Step 2 · Expertise & INR Rates',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: titleColor)),
        const SizedBox(height: 4),
        Text(
          'Tell founders what you mentor on and your preferred pricing.',
          style: TextStyle(fontSize: 12.5, color: subColor),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _roleCtrl,
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(
            labelText: 'Current Role & Company *',
            prefixIcon: Icon(Icons.work_outline_rounded),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _expCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Experience (yrs)',
                  prefixIcon: Icon(Icons.timeline_rounded),
                ),
              ),
            ),
            const SizedBox(width: 10),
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
          ],
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _dailyCtrl,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Full-Day Rate (₹/day) *',
            prefixText: '₹ ',
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _taglineCtrl,
          decoration: const InputDecoration(
            labelText: 'Short Tagline (e.g. Seed pitch deck specialist)',
            prefixIcon: Icon(Icons.auto_awesome_outlined),
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _bioCtrl,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Short Bio & Mentorship Experience',
            alignLabelWithHint: true,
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
            final selected = _selectedSpecialties.contains(s);
            return FilterChip(
              label: Text(s, style: const TextStyle(fontSize: 12)),
              selected: selected,
              onSelected: (v) {
                setState(() {
                  if (v) {
                    _selectedSpecialties.add(s);
                  } else {
                    _selectedSpecialties.remove(s);
                  }
                });
              },
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildStep3(Color titleColor, Color subColor, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Step 3 · Govt ID & Education KYC',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: titleColor)),
        const SizedBox(height: 4),
        Text(
          'Only masked last-4 digits are stored. Documents stay private for Admin verification.',
          style: TextStyle(fontSize: 12.5, color: subColor),
        ),
        const SizedBox(height: 14),
        DropdownButtonFormField<String>(
          initialValue: _govtIdType,
          decoration: const InputDecoration(
            labelText: 'Govt ID Type *',
            prefixIcon: Icon(Icons.badge_outlined),
          ),
          items: _idTypes
              .map((t) => DropdownMenuItem(value: t.value, child: Text(t.label)))
              .toList(),
          onChanged: (v) {
            if (v != null) setState(() => _govtIdType = v);
          },
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _govtIdCtrl,
          decoration: const InputDecoration(
            labelText: 'Govt ID Number / Last 4 digits *',
            hintText: 'e.g. 4821 (auto-masked on server)',
            prefixIcon: Icon(Icons.verified_user_outlined),
          ),
        ),
        const SizedBox(height: 8),
        _DocUploadTile(
          label: 'Upload Govt ID Proof (JPG/PNG/PDF ≤ 5 MB)',
          file: _govtIdFile,
          onTap: () => _pickFile(isGovtId: true),
          isDark: isDark,
        ),
        const SizedBox(height: 14),
        Text('Education Background',
            style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: titleColor)),
        const SizedBox(height: 8),
        TextField(
          controller: _degreeCtrl,
          decoration: const InputDecoration(
            labelText: 'Highest Degree * (e.g. B.Tech, MBA)',
            prefixIcon: Icon(Icons.school_outlined),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              flex: 3,
              child: TextField(
                controller: _institutionCtrl,
                decoration: const InputDecoration(
                  labelText: 'Institution / University *',
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 1,
              child: TextField(
                controller: _gradYearCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Year'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        _DocUploadTile(
          label: 'Upload Degree Certificate (Optional)',
          file: _eduFile,
          onTap: () => _pickFile(isGovtId: false),
          isDark: isDark,
        ),
        const SizedBox(height: 10),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          value: _consentAccepted,
          onChanged: (v) => setState(() => _consentAccepted = v ?? false),
          title: Text(
            'I authorize SprintX Verification Desk to review my Govt ID & education strictly for mentor verification.',
            style: TextStyle(fontSize: 12, color: subColor),
          ),
        ),
      ],
    );
  }

  Widget _buildStep4(Color titleColor, Color subColor, bool isDark) {
    Widget row(String k, String v) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 112,
                child: Text(k, style: TextStyle(fontSize: 12, color: subColor)),
              ),
              Expanded(
                child: Text(
                  v.isEmpty ? '—' : v,
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: titleColor),
                ),
              ),
            ],
          ),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Step 4 · Review & Submit',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: titleColor)),
        const SizedBox(height: 4),
        Text(
          'Dual confirmation emails will be triggered to you & the SprintX Admin Desk.',
          style: TextStyle(fontSize: 12.5, color: subColor),
        ),
        const SizedBox(height: 14),
        row('Name', _nameCtrl.text.trim()),
        row('Email', _emailCtrl.text.trim()),
        row('Phone', _phoneCtrl.text.trim()),
        row('City', _cityCtrl.text.trim()),
        row('Role & Co.', _roleCtrl.text.trim()),
        row('Proposed Rate', '₹${_hourlyCtrl.text.trim()}/hr · ₹${_dailyCtrl.text.trim()}/day'),
        row('Govt ID', '$_govtIdType (masked on server)'),
        row('ID Document', _govtIdFile?.filename ?? 'Not attached'),
        row('Education', '${_degreeCtrl.text.trim()} · ${_institutionCtrl.text.trim()}'),
        row('Edu Certificate', _eduFile?.filename ?? 'Not attached'),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: const Color(0xFF10B981).withValues(alpha: isDark ? 0.16 : 0.10),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Text(
            'After Admin verifies your Govt ID & Education, you will receive an approval email and unlock "Complete Mentor Profile" right inside the app.',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF047857)),
          ),
        ),
      ],
    );
  }

  Widget _buildSuccessView(
    BuildContext context,
    Color titleColor,
    Color subColor,
    bool isDark,
  ) {
    final refCode = (_submittedApp?['reference_code'] ?? 'MNT-2026').toString();
    final email = (_submittedApp?['email'] ?? _emailCtrl.text.trim()).toString();
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: GlassContainer(
          borderRadius: 28,
          blurSigma: 24,
          boxShadow: const [],
          padding: const EdgeInsets.all(24),
          tintColor: isDark
              ? const Color(0xFF0B0B16).withValues(alpha: 0.50)
              : Colors.white.withValues(alpha: 0.56),
          borderColor: const Color(0xFF10B981).withValues(alpha: 0.65),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF10B981).withValues(alpha: 0.18),
                ),
                child: const Icon(
                  Icons.verified_rounded,
                  color: Color(0xFF10B981),
                  size: 36,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Submitted for Verification!',
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: titleColor),
              ),
              const SizedBox(height: 6),
              Text(
                'Reference ID: $refCode',
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF7C3AED),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Confirmation email queued for $email and alert sent to SprintX Admin Verification Desk.\n\nOnce Govt ID & education checks pass, you will receive your approval email and unlock Mentor Profile Setup automatically.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12.5, color: subColor, height: 1.45),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(_submittedApp),
                  child: const Text('Back to Verified Mentors'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DocUploadTile extends StatelessWidget {
  const _DocUploadTile({
    required this.label,
    required this.file,
    required this.onTap,
    required this.isDark,
  });

  final String label;
  final _PickedKycFile? file;
  final VoidCallback onTap;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: file != null
                ? const Color(0xFF10B981).withValues(alpha: 0.6)
                : (isDark
                    ? Colors.white.withValues(alpha: 0.22)
                    : const Color(0xFF7C3AED).withValues(alpha: 0.28)),
          ),
          color: file != null
              ? const Color(0xFF10B981).withValues(alpha: 0.10)
              : Colors.white.withValues(alpha: isDark ? 0.05 : 0.28),
        ),
        child: Row(
          children: [
            Icon(
              file != null ? Icons.check_circle_rounded : Icons.upload_file_rounded,
              color: file != null ? const Color(0xFF10B981) : const Color(0xFF7C3AED),
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                file != null ? '${file!.filename} (${file!.sizeLabel})' : label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: isDark ? Colors.white : const Color(0xFF0F172A),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
