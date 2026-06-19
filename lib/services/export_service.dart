/// MoneyTrace - Export Service
///
/// Generates CSV and PDF reports from transaction data.
/// Files are saved locally via path_provider and can be shared.
library;

import 'dart:io';
import 'package:csv/csv.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../config/constants/app_constants.dart';
import '../models/transaction_model.dart';

class ExportService {
  /// Exports transactions as a CSV file.
  /// Returns the file path of the generated CSV.
  Future<String> exportAsCsv(List<Transaction> transactions) async {
    final rows = <List<dynamic>>[
      // Header row
      ['Date', 'Description', 'Total Amount', 'Participant', 'Owed', 'Paid'],
    ];

    for (final txn in transactions) {
      for (final p in txn.participants) {
        rows.add([
          txn.timestamp.toIso8601String(),
          txn.description,
          txn.totalAmount,
          p.contactName,
          p.amountOwed,
          p.hasPaidBack ? 'Yes' : 'No',
        ]);
      }
    }

    final csvData = const ListToCsvConverter().convert(rows);
    final dir = await getApplicationDocumentsDirectory();
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final file = File('${dir.path}/${AppConstants.csvFileName}_$timestamp.csv');
    await file.writeAsString(csvData);

    return file.path;
  }

  /// Exports transactions as a PDF report.
  /// Returns the file path of the generated PDF.
  Future<String> exportAsPdf(List<Transaction> transactions) async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (context) => [
          pw.Header(
            level: 0,
            child: pw.Text('MoneyTrace Report',
                style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold)),
          ),
          pw.SizedBox(height: 20),
          ...transactions.map((txn) => _buildTransactionBlock(txn)),
        ],
      ),
    );

    final dir = await getApplicationDocumentsDirectory();
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final file = File('${dir.path}/${AppConstants.pdfFileName}_$timestamp.pdf');
    await file.writeAsBytes(await pdf.save());

    return file.path;
  }

  pw.Widget _buildTransactionBlock(Transaction txn) {
    return pw.Container(
      margin: const pw.EdgeInsets.only(bottom: 16),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(txn.description,
              style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
          pw.Text('Total: ₹${txn.totalAmount.toStringAsFixed(2)}'),
          pw.Text('Date: ${txn.timestamp.toString().substring(0, 16)}'),
          pw.SizedBox(height: 8),
          pw.TableHelper.fromTextArray(
            headers: ['Name', 'Amount Owed', 'Status'],
            data: txn.participants
                .map((p) => [
                      p.contactName,
                      '₹${p.amountOwed.toStringAsFixed(2)}',
                      p.hasPaidBack ? '✓ Paid' : 'Pending',
                    ])
                .toList(),
          ),
          pw.Divider(),
        ],
      ),
    );
  }
}
