import 'package:flutter/material.dart';

/// Shared crisp vector brand badges for UPI apps, Card networks, and Wallets.
/// Reused across Events/Cohorts One-Time Checkout, Membership Checkout & Mentors Checkout.
/// Zero external asset bloat — renders sharp on light/dark Liquid Glass & works offline!
class PaymentProviderMark extends StatelessWidget {
  const PaymentProviderMark({
    super.key,
    required this.providerId,
    this.size = 24,
  });

  /// Supported IDs:
  /// UPI: `GPAY`, `PHONEPE`, `PAYTM`, `BHIM`, `UPI_ID`
  /// Cards: `VISA`, `MASTERCARD`, `RUPAY`
  /// Wallets: `AMAZON_PAY`, `MOBIKWIK`
  final String providerId;
  final double size;

  @override
  Widget build(BuildContext context) {
    final key = providerId.toUpperCase();
    switch (key) {
      case 'GPAY':
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white,
            border: Border.all(color: Colors.black.withValues(alpha: 0.08)),
          ),
          child: const CustomPaint(painter: _GoogleGMarkPainter()),
        );
      case 'PHONEPE':
        return Container(
          width: size,
          height: size,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: Color(0xFF5F259F),
          ),
          alignment: Alignment.center,
          child: Text(
            'Pe',
            style: TextStyle(
              color: Colors.white,
              fontSize: size * 0.42,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.4,
            ),
          ),
        );
      case 'PAYTM':
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white,
            border: Border.all(color: const Color(0xFF00BAF2).withValues(alpha: 0.45)),
          ),
          alignment: Alignment.center,
          child: RichText(
            text: TextSpan(
              style: TextStyle(
                fontSize: size * 0.28,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.3,
              ),
              children: const [
                TextSpan(text: 'P', style: TextStyle(color: Color(0xFF002970))),
                TextSpan(text: 'tm', style: TextStyle(color: Color(0xFF00BAF2))),
              ],
            ),
          ),
        );
      case 'BHIM':
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white,
            border: Border.all(color: const Color(0xFF008938).withValues(alpha: 0.40)),
          ),
          child: const CustomPaint(painter: _BhimMarkPainter()),
        );
      case 'UPI_ID':
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xFF0F766E).withValues(alpha: 0.14),
            border: Border.all(color: const Color(0xFF0F766E).withValues(alpha: 0.45)),
          ),
          alignment: Alignment.center,
          child: Text(
            '@',
            style: TextStyle(
              color: const Color(0xFF0F766E),
              fontSize: size * 0.56,
              fontWeight: FontWeight.w900,
            ),
          ),
        );
      case 'AMAZON_PAY':
        return Container(
          width: size,
          height: size,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: Color(0xFF232F3E),
          ),
          alignment: Alignment.center,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'a',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: size * 0.48,
                  height: 0.9,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Container(
                width: size * 0.42,
                height: size * 0.09,
                decoration: BoxDecoration(
                  color: const Color(0xFFFF9900),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ],
          ),
        );
      case 'MOBIKWIK':
        return Container(
          width: size,
          height: size,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: Color(0xFF1D4ED8),
          ),
          alignment: Alignment.center,
          child: Text(
            'M',
            style: TextStyle(
              color: Colors.white,
              fontSize: size * 0.48,
              fontWeight: FontWeight.w900,
            ),
          ),
        );
      default:
        return Container(
          width: size,
          height: size,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: Color(0xFF7C3AED),
          ),
          child: Icon(Icons.payment_rounded, color: Colors.white, size: size * 0.56),
        );
    }
  }
}

/// Detects card network from live digits prefix (no full number ever persisted!).
String detectCardNetwork(String rawDigits) {
  final d = rawDigits.replaceAll(RegExp(r'\D'), '');
  if (d.startsWith('34') || d.startsWith('37')) return 'AMEX';
  if (d.startsWith('4')) return 'VISA';
  if (d.startsWith('60') ||
      d.startsWith('65') ||
      d.startsWith('81') ||
      d.startsWith('82') ||
      d.startsWith('508')) {
    return 'RUPAY';
  }
  if (d.startsWith('5') || d.startsWith('2')) return 'MASTERCARD';
  return 'VISA';
}

/// Crisp rectangular brand badge for saved tokenized cards (`VISA`, `MASTERCARD`, `RUPAY`, `AMEX`).
class CardBrandBadge extends StatelessWidget {
  const CardBrandBadge({super.key, required this.brand, this.height = 24});

  final String brand;
  final double height;

  @override
  Widget build(BuildContext context) {
    final key = brand.toUpperCase();
    switch (key) {
      case 'AMEX':
        return _MiniBrandPill(
          bg: const Color(0xFF006FCF),
          child: Text(
            'AMEX',
            style: TextStyle(
              color: Colors.white,
              fontSize: height * 0.34,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.4,
            ),
          ),
        );
      case 'MASTERCARD':
        return Container(
          height: height,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: Colors.black.withValues(alpha: 0.12)),
          ),
          alignment: Alignment.center,
          child: SizedBox(
            width: height * 1.15,
            height: height * 0.72,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned(
                  left: 1,
                  child: CircleAvatar(
                    radius: height * 0.30,
                    backgroundColor: const Color(0xFFEB001B),
                  ),
                ),
                Positioned(
                  right: 1,
                  child: CircleAvatar(
                    radius: height * 0.30,
                    backgroundColor: const Color(0xCCFF9F00),
                  ),
                ),
              ],
            ),
          ),
        );
      case 'RUPAY':
        return Container(
          height: height,
          padding: const EdgeInsets.symmetric(horizontal: 7),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: const Color(0xFF097939).withValues(alpha: 0.35)),
          ),
          alignment: Alignment.center,
          child: RichText(
            text: TextSpan(
              style: TextStyle(
                fontSize: height * 0.36,
                fontWeight: FontWeight.w900,
                fontStyle: FontStyle.italic,
              ),
              children: const [
                TextSpan(text: 'Ru', style: TextStyle(color: Color(0xFF1A237E))),
                TextSpan(text: 'Pay', style: TextStyle(color: Color(0xFF097939))),
              ],
            ),
          ),
        );
      default:
        return Container(
          height: height,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: const Color(0xFF1A1F71),
            borderRadius: BorderRadius.circular(6),
          ),
          alignment: Alignment.center,
          child: Text(
            'VISA',
            style: TextStyle(
              color: Colors.white,
              fontSize: height * 0.38,
              fontWeight: FontWeight.w900,
              fontStyle: FontStyle.italic,
              letterSpacing: 0.6,
            ),
          ),
        );
    }
  }
}

/// Compact inline pill cluster for Card networks (`VISA`, `Mastercard`, `RuPay`, `Amex`).
class CardNetworkBadgesRow extends StatelessWidget {
  const CardNetworkBadgesRow({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: const [
        CardBrandBadge(brand: 'VISA', height: 18),
        SizedBox(width: 4),
        CardBrandBadge(brand: 'MASTERCARD', height: 18),
        SizedBox(width: 4),
        CardBrandBadge(brand: 'RUPAY', height: 18),
      ],
    );
  }
}

/// Compact inline pill cluster for Wallets (`Amazon Pay`, `Paytm`, `MobiKwik`).
class WalletBadgesRow extends StatelessWidget {
  const WalletBadgesRow({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: const [
        PaymentProviderMark(providerId: 'AMAZON_PAY', size: 20),
        SizedBox(width: 4),
        PaymentProviderMark(providerId: 'PAYTM', size: 20),
        SizedBox(width: 4),
        PaymentProviderMark(providerId: 'MOBIKWIK', size: 20),
      ],
    );
  }
}

class _MiniBrandPill extends StatelessWidget {
  const _MiniBrandPill({required this.bg, required this.child});

  final Color bg;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 18,
      padding: const EdgeInsets.symmetric(horizontal: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(5),
      ),
      alignment: Alignment.center,
      child: child,
    );
  }
}

/// Selectable liquid-glass branded chip for UPI Apps & Wallets.
class PaymentOptionChip extends StatelessWidget {
  const PaymentOptionChip({
    super.key,
    required this.providerId,
    required this.label,
    required this.selected,
    required this.onTap,
    this.accentColor = const Color(0xFF7C3AED),
  });

  final String providerId;
  final String label;
  final bool selected;
  final Color accentColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final borderColor = selected
        ? accentColor
        : (isDark ? Colors.white.withValues(alpha: 0.22) : Colors.black.withValues(alpha: 0.12));
    final bgColor = selected
        ? accentColor.withValues(alpha: isDark ? 0.28 : 0.14)
        : (isDark ? Colors.white.withValues(alpha: 0.08) : Colors.white.withValues(alpha: 0.85));

    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.fromLTRB(6, 6, 10, 6),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: borderColor, width: selected ? 1.6 : 1.0),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              PaymentProviderMark(providerId: providerId, size: 22),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  color: isDark ? Colors.white : const Color(0xFF0F172A),
                ),
              ),
              if (selected) ...[
                const SizedBox(width: 4),
                Icon(Icons.check_circle_rounded, size: 14, color: accentColor),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _GoogleGMarkPainter extends CustomPainter {
  const _GoogleGMarkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = size.width * 0.31;
    final rect = Rect.fromCircle(center: center, radius: r);
    final stroke = size.width * 0.14;
    Paint p(Color c) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.butt;

    canvas.drawArc(rect, -0.55, 1.35, false, p(const Color(0xFF4285F4))); // Blue
    canvas.drawArc(rect, 0.80, 1.35, false, p(const Color(0xFF34A853))); // Green
    canvas.drawArc(rect, 2.15, 1.15, false, p(const Color(0xFFFBBC05))); // Yellow
    canvas.drawArc(rect, 3.30, 1.85, false, p(const Color(0xFFEA4335))); // Red
    canvas.drawLine(
      Offset(center.dx, center.dy),
      Offset(center.dx + r + stroke * 0.22, center.dy),
      p(const Color(0xFF4285F4)),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _BhimMarkPainter extends CustomPainter {
  const _BhimMarkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final saffron = Paint()..color = const Color(0xFFF47920);
    final green = Paint()..color = const Color(0xFF008938);

    final p1 = Path()
      ..moveTo(size.width * 0.34, size.height * 0.24)
      ..lineTo(size.width * 0.62, size.height * 0.50)
      ..lineTo(size.width * 0.34, size.height * 0.76)
      ..lineTo(size.width * 0.44, size.height * 0.50)
      ..close();
    final p2 = Path()
      ..moveTo(size.width * 0.48, size.height * 0.24)
      ..lineTo(size.width * 0.76, size.height * 0.50)
      ..lineTo(size.width * 0.48, size.height * 0.76)
      ..lineTo(size.width * 0.58, size.height * 0.50)
      ..close();

    canvas.drawPath(p1, saffron);
    canvas.drawPath(p2, green);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
