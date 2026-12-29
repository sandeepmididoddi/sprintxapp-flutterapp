import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../domain/events_models.dart';

/// Builds a crisp vector GST Tax Invoice + Scannable QR Boarding Pass PDF
/// directly on device (`pdf` + `printing` — works offline on Android/iOS/Web, ₹0 server cost!).
class TicketInvoicePdfService {
  TicketInvoicePdfService._();

  static Future<Uint8List> buildPdfBytes(EventTicketRecord ticket) async {
    final doc = pw.Document(
      title: 'SprintX Pass ${ticket.ticketCode}',
      author: 'SprintX Global Systems',
    );
    final isCohort = ticket.bookingKind.toUpperCase() == 'COHORT';
    final kindLabel = isCohort ? 'COHORT PASS' : 'EVENT TICKET';
    final invNo = ticket.invoiceNumber.isNotEmpty
        ? ticket.invoiceNumber
        : 'INV-${isCohort ? 'CHT' : 'EVT'}-${ticket.bookedAt.year}-${ticket.ticketCode.split('-').last}';
    final baseInr = ticket.baseInr > 0
        ? ticket.baseInr
        : (ticket.totalPaidInr - ticket.gstInr + ticket.discountInr).clamp(0, ticket.totalPaidInr + ticket.discountInr);

    final primary = PdfColor.fromHex('#6D28D9');
    final slate = PdfColor.fromHex('#0F172A');
    final muted = PdfColor.fromHex('#475569');
    final softBg = PdfColor.fromHex('#F5F3FF');
    final green = PdfColor.fromHex('#059669');

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            // Header Banner
            pw.Container(
              padding: const pw.EdgeInsets.all(18),
              decoration: pw.BoxDecoration(
                color: primary,
                borderRadius: pw.BorderRadius.circular(14),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                crossAxisAlignment: pw.CrossAxisAlignment.center,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'SprintX Global Systems',
                        style: pw.TextStyle(
                          color: PdfColors.white,
                          fontSize: 18,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.SizedBox(height: 3),
                      pw.Text(
                        'Tax Invoice & Verified QR Entry Pass · One-Time Only',
                        style: const pw.TextStyle(
                          color: PdfColors.white,
                          fontSize: 9.5,
                        ),
                      ),
                    ],
                  ),
                  pw.Container(
                    padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: pw.BoxDecoration(
                      color: PdfColors.white,
                      borderRadius: pw.BorderRadius.circular(99),
                    ),
                    child: pw.Text(
                      kindLabel,
                      style: pw.TextStyle(
                        color: primary,
                        fontSize: 9,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 18),

            // Scannable QR Pass Section
            pw.Container(
              padding: const pw.EdgeInsets.all(16),
              decoration: pw.BoxDecoration(
                color: softBg,
                borderRadius: pw.BorderRadius.circular(14),
                border: pw.Border.all(color: primary, width: 0.8),
              ),
              child: pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.center,
                children: [
                  pw.Container(
                    padding: const pw.EdgeInsets.all(8),
                    decoration: pw.BoxDecoration(
                      color: PdfColors.white,
                      borderRadius: pw.BorderRadius.circular(10),
                    ),
                    child: pw.BarcodeWidget(
                      barcode: pw.Barcode.qrCode(),
                      data: ticket.ticketCode,
                      width: 110,
                      height: 110,
                      color: slate,
                    ),
                  ),
                  pw.SizedBox(width: 18),
                  pw.Expanded(
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          ticket.eventTitle,
                          style: pw.TextStyle(
                            color: slate,
                            fontSize: 15,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        pw.SizedBox(height: 6),
                        _kv('Attendee', ticket.attendeeName, slate, muted),
                        if (ticket.attendeeEmail.isNotEmpty)
                          _kv('Email', ticket.attendeeEmail, slate, muted),
                        _kv('Date & Time', ticket.dateLine, slate, muted),
                        _kv('Venue', '${ticket.venue} (${ticket.city})', slate, muted),
                        _kv('Seats', '${ticket.qty} Seat(s)', slate, muted),
                        pw.SizedBox(height: 4),
                        pw.Text(
                          'QR Code: ${ticket.ticketCode} (Zero PII encoded)',
                          style: pw.TextStyle(
                            color: green,
                            fontSize: 9.5,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 18),

            // Invoice Meta
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text('Invoice Number', style: pw.TextStyle(fontSize: 9, color: muted)),
                    pw.Text(invNo, style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: slate)),
                  ],
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text('Payment Mode', style: pw.TextStyle(fontSize: 9, color: muted)),
                    pw.Text(
                      '${ticket.paymentMethod} (NO AutoPay)',
                      style: pw.TextStyle(fontSize: 10.5, fontWeight: pw.FontWeight.bold, color: slate),
                    ),
                  ],
                ),
              ],
            ),
            pw.SizedBox(height: 12),

            // Line Items Table
            pw.Table(
              border: pw.TableBorder.all(color: PdfColor.fromHex('#CBD5E1'), width: 0.6),
              columnWidths: {
                0: const pw.FlexColumnWidth(4),
                1: const pw.FlexColumnWidth(1.2),
                2: const pw.FlexColumnWidth(1.8),
              },
              children: [
                pw.TableRow(
                  decoration: pw.BoxDecoration(color: softBg),
                  children: [
                    _cell('Description (SAC 998596)', bold: true, color: slate),
                    _cell('Qty', bold: true, color: slate, align: pw.TextAlign.center),
                    _cell('Amount (INR)', bold: true, color: slate, align: pw.TextAlign.right),
                  ],
                ),
                pw.TableRow(
                  children: [
                    _cell('${ticket.eventTitle} — $kindLabel', color: slate),
                    _cell('${ticket.qty}', color: slate, align: pw.TextAlign.center),
                    _cell('INR $baseInr.00', color: slate, align: pw.TextAlign.right),
                  ],
                ),
                if (ticket.discountInr > 0)
                  pw.TableRow(
                    children: [
                      _cell('Promo Discount', color: green),
                      _cell('-', color: green, align: pw.TextAlign.center),
                      _cell('- INR ${ticket.discountInr}.00', color: green, align: pw.TextAlign.right),
                    ],
                  ),
                pw.TableRow(
                  children: [
                    _cell('GST (18%)', color: muted),
                    _cell('-', color: muted, align: pw.TextAlign.center),
                    _cell('INR ${ticket.gstInr}.00', color: muted, align: pw.TextAlign.right),
                  ],
                ),
                pw.TableRow(
                  decoration: pw.BoxDecoration(color: softBg),
                  children: [
                    _cell('Total Paid (One-Time)', bold: true, color: slate),
                    _cell('${ticket.qty}', bold: true, color: slate, align: pw.TextAlign.center),
                    _cell('INR ${ticket.totalPaidInr}.00', bold: true, color: primary, align: pw.TextAlign.right),
                  ],
                ),
              ],
            ),
            pw.SizedBox(height: 16),

            pw.Text(
              'Organizer: ${ticket.organizer} · Status: ${ticket.status} · Order Ref: ${ticket.orderId ?? ticket.ticketCode}',
              style: pw.TextStyle(fontSize: 9, color: muted),
            ),
            pw.Spacer(),
            pw.Divider(color: PdfColor.fromHex('#CBD5E1')),
            pw.Text(
              'SprintX Global Systems Pvt. Ltd. · Hyderabad, Telangana, India · GSTIN: 36AAECS0000A1Z5 (Preview)\n'
              'Present this QR pass at entry. Do not share this code publicly. One-time payment — zero recurring charges.',
              style: pw.TextStyle(fontSize: 8.5, color: muted),
              textAlign: pw.TextAlign.center,
            ),
          ],
        ),
      ),
    );

    return doc.save();
  }

  static Future<void> shareOrDownload(EventTicketRecord ticket) async {
    final bytes = await buildPdfBytes(ticket);
    await Printing.sharePdf(
      bytes: bytes,
      filename: 'SprintX_${ticket.ticketCode}_Invoice.pdf',
    );
  }

  static pw.Widget _kv(String k, String v, PdfColor slate, PdfColor muted) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 3),
      child: pw.RichText(
        text: pw.TextSpan(
          children: [
            pw.TextSpan(text: '$k: ', style: pw.TextStyle(fontSize: 9.5, color: muted, fontWeight: pw.FontWeight.bold)),
            pw.TextSpan(text: v, style: pw.TextStyle(fontSize: 9.5, color: slate)),
          ],
        ),
      ),
    );
  }

  static pw.Widget _cell(
    String text, {
    bool bold = false,
    required PdfColor color,
    pw.TextAlign align = pw.TextAlign.left,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: pw.Text(
        text,
        textAlign: align,
        style: pw.TextStyle(
          fontSize: 10,
          color: color,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
        ),
      ),
    );
  }
}
