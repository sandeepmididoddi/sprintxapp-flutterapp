import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/glass_widgets.dart';
import '../../../core/widgets/sprintx_alert_toast.dart';
import '../domain/membership_models.dart';

enum PaymentOutcome { success, pending, failed }

/// Full-screen animated Payment Outcome trio matching the user's 4 references:
/// - **Success:** Paytm-style emerald screen with 3-layer pulsing scalloped rosette rings +
///   animated checkmark stroke + completion latency + `AutoPay Mandate Active` badge!
/// - **Pending:** Warm amber screen with pulsing clock/waveform ring + live `3s` auto-check!
/// - **Failed:** Crisp crimson screen with subtle shake + stop/cross ring + retry actions!
class PaymentResultScreen extends StatefulWidget {
  const PaymentResultScreen({
    super.key,
    required this.outcome,
    required this.planName,
    required this.amountInr,
    required this.paymentMethod,
    required this.isAutoPay,
    this.invoice,
    this.latencySeconds = 1.42,
    this.failureReason = 'UPI PIN declined or bank network timed out.',
  });

  final PaymentOutcome outcome;
  final String planName;
  final int amountInr;
  final String paymentMethod;
  final bool isAutoPay;
  final MembershipInvoice? invoice;
  final double latencySeconds;
  final String failureReason;

  @override
  State<PaymentResultScreen> createState() => _PaymentResultScreenState();
}

class _PaymentResultScreenState extends State<PaymentResultScreen> with TickerProviderStateMixin {
  late final AnimationController _entryCtrl;
  late final AnimationController _pulseCtrl;
  late PaymentOutcome _outcome;
  int _checkSeconds = 3;
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    _outcome = widget.outcome;
    _entryCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1900),
    )..repeat(reverse: true);

    if (_outcome == PaymentOutcome.success) {
      HapticFeedback.heavyImpact();
    } else if (_outcome == PaymentOutcome.failed) {
      HapticFeedback.vibrate();
    } else {
      _startPendingCountdown();
    }
  }

  void _startPendingCountdown() {
    _pollTimer?.cancel();
    _checkSeconds = 3;
    _pollTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted || _outcome != PaymentOutcome.pending) {
        t.cancel();
        return;
      }
      setState(() {
        _checkSeconds = _checkSeconds <= 1 ? 3 : _checkSeconds - 1;
      });
    });
  }

  void _resolvePendingToSuccess() {
    _pollTimer?.cancel();
    HapticFeedback.heavyImpact();
    setState(() => _outcome = PaymentOutcome.success);
    _entryCtrl.forward(from: 0);
    showSprintXAlertToast(
      context,
      type: SprintXAlertType.success,
      title: 'Payment Confirmed!',
      message: 'Bank confirmed your ₹${widget.amountInr} payment via webhook.',
    );
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _entryCtrl.dispose();
    _pulseCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = switch (_outcome) {
      PaymentOutcome.success => const [Color(0xFF16A34A), Color(0xFF0B8A49), Color(0xFF065F46)],
      PaymentOutcome.pending => const [Color(0xFFF59E0B), Color(0xFFD97706), Color(0xFF92400E)],
      PaymentOutcome.failed => const [Color(0xFFEF4444), Color(0xFFDC2626), Color(0xFF7F1D1D)],
    };

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: colors,
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Top bar label
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'SprintX Pay',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.3,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        widget.isAutoPay ? 'AUTOPAY' : 'ONE-TIME',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              // Status title & bold INR amount
              Text(
                switch (_outcome) {
                  PaymentOutcome.success => 'Paid to SprintX ${widget.planName}',
                  PaymentOutcome.pending =>
                    widget.isAutoPay ? 'Mandate Approval Pending' : 'Payment Processing',
                  PaymentOutcome.failed => 'Payment Failed',
                },
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.92),
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '₹${widget.amountInr}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 48,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -1.2,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                switch (_outcome) {
                  PaymentOutcome.success =>
                    'Payment completed in ${widget.latencySeconds.toStringAsFixed(2)} Sec ⚡',
                  PaymentOutcome.pending =>
                    'Auto-checking with bank in ${_checkSeconds}s · Do not close app',
                  PaymentOutcome.failed => widget.failureReason,
                },
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.88),
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const Spacer(),
              // Animated Hero Graphic (Paytm scalloped rosette / Pending clock / Failed shake)
              _buildCenterGraphic(),
              const Spacer(),
              // Bottom Glass Summary & Action Card
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
                child: GlassContainer(
                  forceDark: true,
                  borderRadius: 24,
                  blurSigma: 20,
                  boxShadow: const [],
                  tintColor: Colors.black.withValues(alpha: 0.24),
                  borderColor: Colors.white.withValues(alpha: 0.28),
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_outcome == PaymentOutcome.success && widget.isAutoPay)
                        Container(
                          width: double.infinity,
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.autorenew_rounded, color: Colors.white, size: 18),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'AutoPay Mandate Active · 24h pre-debit notice enabled',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.95),
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      if (_outcome == PaymentOutcome.pending)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Text(
                            'If money was debited, it will auto-confirm or refund within 5–7 business days.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.90),
                              fontSize: 12,
                              height: 1.35,
                            ),
                          ),
                        ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            widget.paymentMethod,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            widget.invoice?.invoiceNumber ?? 'PREVIEW-TXN',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      if (_outcome == PaymentOutcome.success)
                        SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: const Color(0xFF065F46),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            onPressed: () => Navigator.of(context).pop(true),
                            child: const Text(
                              'Done · Back to Profile',
                              style: TextStyle(fontWeight: FontWeight.w800),
                            ),
                          ),
                        )
                      else if (_outcome == PaymentOutcome.pending)
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(0, 46),
                                  foregroundColor: Colors.white,
                                  side: const BorderSide(color: Colors.white70),
                                ),
                                onPressed: () => Navigator.of(context).pop(false),
                                child: const Text('Close'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  minimumSize: const Size(0, 46),
                                  backgroundColor: Colors.white,
                                  foregroundColor: const Color(0xFF92400E),
                                ),
                                onPressed: _resolvePendingToSuccess,
                                child: const Text(
                                  'Simulate Paid',
                                  style: TextStyle(fontWeight: FontWeight.w800),
                                ),
                              ),
                            ),
                          ],
                        )
                      else
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(0, 46),
                                  foregroundColor: Colors.white,
                                  side: const BorderSide(color: Colors.white70),
                                ),
                                onPressed: () => Navigator.of(context).pop(false),
                                child: const Text('Switch Method'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  minimumSize: const Size(0, 46),
                                  backgroundColor: Colors.white,
                                  foregroundColor: const Color(0xFF991B1B),
                                ),
                                onPressed: () => Navigator.of(context).pop(false),
                                child: const Text(
                                  'Retry Payment',
                                  style: TextStyle(fontWeight: FontWeight.w800),
                                ),
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCenterGraphic() {
    if (_outcome == PaymentOutcome.success) {
      // Paytm-style 3-layer pulsing scalloped rosette rings + crisp animated checkmark!
      return AnimatedBuilder(
        animation: Listenable.merge([_entryCtrl, _pulseCtrl]),
        builder: (_, _) {
          final pop = Curves.elasticOut.transform(_entryCtrl.value.clamp(0.0, 1.0));
          final pulse = _pulseCtrl.value;
          return SizedBox(
            width: 240,
            height: 240,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Transform.scale(
                  scale: 0.85 + pop * 0.15 + pulse * 0.08,
                  child: CustomPaint(
                    size: const Size(236, 236),
                    painter: _ScallopedRosettePainter(
                      color: Colors.white.withValues(alpha: 0.16),
                      lobes: 12,
                    ),
                  ),
                ),
                Transform.scale(
                  scale: 0.72 + pop * 0.28 + pulse * 0.05,
                  child: CustomPaint(
                    size: const Size(168, 168),
                    painter: _ScallopedRosettePainter(
                      color: const Color(0xFF86EFAC).withValues(alpha: 0.55),
                      lobes: 12,
                    ),
                  ),
                ),
                Transform.scale(
                  scale: 0.55 + pop * 0.45,
                  child: CustomPaint(
                    size: const Size(106, 106),
                    painter: _ScallopedRosettePainter(
                      color: const Color(0xFF16A34A),
                      lobes: 12,
                    ),
                  ),
                ),
                Transform.scale(
                  scale: pop.clamp(0.0, 1.15),
                  child: const Icon(Icons.check_rounded, color: Colors.white, size: 54),
                ),
              ],
            ),
          );
        },
      );
    }

    if (_outcome == PaymentOutcome.pending) {
      return AnimatedBuilder(
        animation: _pulseCtrl,
        builder: (_, _) {
          final p = _pulseCtrl.value;
          return SizedBox(
            width: 200,
            height: 200,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: 150 + p * 44,
                  height: 150 + p * 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.12 * (1 - p * 0.4)),
                  ),
                ),
                Container(
                  width: 126 + p * 14,
                  height: 126 + p * 14,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.20),
                  ),
                ),
                Container(
                  width: 96,
                  height: 96,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white,
                  ),
                  child: const Icon(
                    Icons.schedule_rounded,
                    color: Color(0xFFD97706),
                    size: 52,
                  ),
                ),
              ],
            ),
          );
        },
      );
    }

    // Failed state — gentle horizontal shake + crimson stop/cross badge
    return AnimatedBuilder(
      animation: _entryCtrl,
      builder: (_, _) {
        final shake =
            math.sin(_entryCtrl.value * math.pi * 5) * (1 - _entryCtrl.value) * 14;
        return Transform.translate(
          offset: Offset(shake, 0),
          child: SizedBox(
            width: 190,
            height: 190,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: 170,
                  height: 170,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.14),
                  ),
                ),
                Container(
                  width: 128,
                  height: 128,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.24),
                  ),
                ),
                Container(
                  width: 94,
                  height: 94,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white,
                  ),
                  child: const Icon(
                    Icons.close_rounded,
                    color: Color(0xFFDC2626),
                    size: 54,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ScallopedRosettePainter extends CustomPainter {
  const _ScallopedRosettePainter({required this.color, this.lobes = 12});

  final Color color;
  final int lobes;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final baseR = size.width * 0.42;
    final amp = size.width * 0.068;
    final path = Path();
    const steps = 180;
    for (var i = 0; i <= steps; i++) {
      final theta = (i / steps) * 2 * math.pi;
      final r = baseR + amp * math.sin(theta * lobes);
      final x = cx + r * math.cos(theta);
      final y = cy + r * math.sin(theta);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _ScallopedRosettePainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.lobes != lobes;
}
