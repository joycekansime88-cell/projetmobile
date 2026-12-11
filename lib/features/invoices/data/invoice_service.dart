import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/utils/currency_utils.dart';
import '../../../core/utils/date_utils.dart';
import '../../orders/domain/order_models.dart';
import '../../payments/domain/payment.dart';
import '../../settings/data/settings_repository.dart';

class InvoiceService {
  Future<pw.Document> buildPdf({
    required Order order,
    required AppSettings settings,
    List<Payment> payments = const [],
  }) async {
    final doc = pw.Document();
    final paid = order.paidAmount;
    final remaining = order.remaining;
    final method = payments.isNotEmpty
        ? PaymentMethod.label(payments.first.method)
        : '-';

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                settings.pizzeriaName,
                style: pw.TextStyle(
                  fontSize: 22,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.red800,
                ),
              ),
              if (settings.address.isNotEmpty) pw.Text(settings.address),
              if (settings.phone.isNotEmpty) pw.Text(settings.phone),
              pw.SizedBox(height: 16),
              pw.Divider(),
              pw.SizedBox(height: 8),
              pw.Text('FACTURE / REÇU',
                  style: pw.TextStyle(
                      fontSize: 16, fontWeight: pw.FontWeight.bold)),
              pw.SizedBox(height: 8),
              pw.Text('N° commande : ${order.orderNumber}'),
              pw.Text(
                'Date : ${AppDateUtils.format(AppDateUtils.tryParse(order.createdAt) ?? DateTime.now())}',
              ),
              pw.Text(
                'Client : ${order.customerName?.isNotEmpty == true ? order.customerName! : 'Client passage'}',
              ),
              if (order.customerPhone?.isNotEmpty == true)
                pw.Text('Tél : ${order.customerPhone}'),
              pw.Text(
                'Mode : ${ConsumptionMode.label(order.consumptionMode)}',
              ),
              pw.SizedBox(height: 16),
              pw.TableHelper.fromTextArray(
                headers: ['Produit', 'Taille', 'Qté', 'P.U.', 'Total'],
                data: order.items
                    .map(
                      (i) => [
                        i.productName,
                        ProductSize.label(i.size),
                        '${i.quantity}',
                        CurrencyUtils.format(i.unitPrice,
                            currency: settings.currency),
                        CurrencyUtils.format(i.lineTotal,
                            currency: settings.currency),
                      ],
                    )
                    .toList(),
                headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                headerDecoration:
                    const pw.BoxDecoration(color: PdfColors.grey300),
                cellAlignment: pw.Alignment.centerLeft,
              ),
              pw.SizedBox(height: 16),
              pw.Align(
                alignment: pw.Alignment.centerRight,
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text(
                      'Sous-total : ${CurrencyUtils.format(order.subtotal, currency: settings.currency)}',
                    ),
                    if (order.discount > 0)
                      pw.Text(
                        'Réduction : -${CurrencyUtils.format(order.discount, currency: settings.currency)}',
                      ),
                    if (order.deliveryFee > 0)
                      pw.Text(
                        'Livraison : ${CurrencyUtils.format(order.deliveryFee, currency: settings.currency)}',
                      ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      'TOTAL : ${CurrencyUtils.format(order.total, currency: settings.currency)}',
                      style: pw.TextStyle(
                        fontSize: 14,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.Text(
                      'Payé : ${CurrencyUtils.format(paid, currency: settings.currency)}',
                    ),
                    pw.Text(
                      'Reste : ${CurrencyUtils.format(remaining, currency: settings.currency)}',
                    ),
                    pw.Text('Mode de paiement : $method'),
                  ],
                ),
              ),
              pw.Spacer(),
              pw.Divider(),
              pw.Center(child: pw.Text(settings.receiptFooter)),
            ],
          );
        },
      ),
    );
    return doc;
  }

  Future<void> preview({
    required Order order,
    required AppSettings settings,
    List<Payment> payments = const [],
  }) async {
    final doc = await buildPdf(
      order: order,
      settings: settings,
      payments: payments,
    );
    await Printing.layoutPdf(onLayout: (_) => doc.save());
  }

  Future<void> share({
    required Order order,
    required AppSettings settings,
    List<Payment> payments = const [],
  }) async {
    final doc = await buildPdf(
      order: order,
      settings: settings,
      payments: payments,
    );
    await Printing.sharePdf(
      bytes: await doc.save(),
      filename: '${order.orderNumber}.pdf',
    );
  }
}
