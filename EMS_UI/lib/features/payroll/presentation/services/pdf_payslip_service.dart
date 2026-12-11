import 'dart:io';
import 'package:flutter/material.dart'
    show BuildContext, ScaffoldMessenger, SnackBar, SnackBarBehavior, Text, debugPrint;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:ems/features/payroll/domain/entities/payroll_models.dart';

class PdfPayslipService {
  static Future<pw.Document> buildPdf({
    required PayrollRecord record,
    required String employeeName,
    required String employeeCode,
    required String jobTitle,
    required String department,
    required String currency,
  }) async {
    final pdf = pw.Document();

    final pdfTheme = pw.ThemeData.withFont(
      base: await PdfGoogleFonts.openSansRegular(),
      bold: await PdfGoogleFonts.openSansBold(),
    );

    final primaryColor = PdfColor.fromHex('#0D47A1');
    final darkBg = PdfColor.fromHex('#F4F6F9');
    final lightGrey = PdfColor.fromHex('#E0E0E0');

    pdf.addPage(
      pw.Page(
        theme: pdfTheme,
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // Header
              pw.Container(
                padding: const pw.EdgeInsets.all(16),
                decoration: pw.BoxDecoration(
                  color: primaryColor,
                  borderRadius: pw.BorderRadius.circular(8),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'EMS - Employee Management System',
                          style: pw.TextStyle(
                            color: PdfColors.white,
                            fontSize: 18,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        pw.SizedBox(height: 4),
                        pw.Text(
                          'Official Monthly Salary Payslip',
                          style: const pw.TextStyle(
                            color: PdfColors.white,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.end,
                      children: [
                        pw.Text(
                          'PAYSLIP',
                          style: pw.TextStyle(
                            color: PdfColors.white,
                            fontSize: 20,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        pw.Text(
                          'Period: ${record.period}',
                          style: const pw.TextStyle(
                            color: PdfColors.white,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 20),

              // Employee Info Box
              pw.Container(
                padding: const pw.EdgeInsets.all(14),
                decoration: pw.BoxDecoration(
                  color: darkBg,
                  borderRadius: pw.BorderRadius.circular(6),
                  border: pw.Border.all(color: lightGrey),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text('Employee Name: $employeeName',
                            style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                        pw.SizedBox(height: 4),
                        pw.Text('Employee Code: $employeeCode'),
                        pw.SizedBox(height: 4),
                        pw.Text('Job Title: $jobTitle'),
                      ],
                    ),
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text('Department: $department'),
                        pw.SizedBox(height: 4),
                        pw.Text('Payout Date: ${record.payoutDate}'),
                        pw.SizedBox(height: 4),
                        pw.Text('Status: ${record.payStatus}',
                            style: pw.TextStyle(
                              fontWeight: pw.FontWeight.bold,
                              color: record.payStatus.toLowerCase() == 'paid'
                                  ? PdfColors.green800
                                  : PdfColors.orange800,
                            )),
                      ],
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 20),

              // Earnings Table Header
              pw.Text('Earnings & Bonuses',
                  style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, color: primaryColor)),
              pw.SizedBox(height: 6),
              pw.Table(
                border: pw.TableBorder.all(color: lightGrey, width: 0.5),
                children: [
                  pw.TableRow(
                    decoration: pw.BoxDecoration(color: primaryColor),
                    children: [
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(8),
                        child: pw.Text('Description / Component',
                            style: pw.TextStyle(color: PdfColors.white, fontWeight: pw.FontWeight.bold)),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(8),
                        child: pw.Text('Details / Reasons',
                            style: pw.TextStyle(color: PdfColors.white, fontWeight: pw.FontWeight.bold)),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(8),
                        child: pw.Text('Amount ($currency)',
                            style: pw.TextStyle(color: PdfColors.white, fontWeight: pw.FontWeight.bold),
                            textAlign: pw.TextAlign.right),
                      ),
                    ],
                  ),
                  pw.TableRow(children: [
                    pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text('Basic Salary')),
                    pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text('Base contract salary')),
                    pw.Padding(
                        padding: const pw.EdgeInsets.all(8),
                        child: pw.Text(record.basic.toStringAsFixed(2), textAlign: pw.TextAlign.right)),
                  ]),
                  pw.TableRow(children: [
                    pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text('Bonus Payment')),
                    pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text(record.bonusReason)),
                    pw.Padding(
                        padding: const pw.EdgeInsets.all(8),
                        child: pw.Text(record.bonus.toStringAsFixed(2), textAlign: pw.TextAlign.right)),
                  ]),
                  pw.TableRow(children: [
                    pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text('Overtime Payment')),
                    pw.Padding(
                        padding: const pw.EdgeInsets.all(8),
                        child: pw.Text('${record.overtimeHours.toStringAsFixed(1)} hours overtime')),
                    pw.Padding(
                        padding: const pw.EdgeInsets.all(8),
                        child: pw.Text(record.overtime.toStringAsFixed(2), textAlign: pw.TextAlign.right)),
                  ]),
                ],
              ),
              pw.SizedBox(height: 16),

              // Deductions Table Header
              pw.Text('Deductions',
                  style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, color: PdfColors.red800)),
              pw.SizedBox(height: 6),
              pw.Table(
                border: pw.TableBorder.all(color: lightGrey, width: 0.5),
                children: [
                  pw.TableRow(
                    decoration: const pw.BoxDecoration(color: PdfColors.red800),
                    children: [
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(8),
                        child: pw.Text('Deduction Type',
                            style: pw.TextStyle(color: PdfColors.white, fontWeight: pw.FontWeight.bold)),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(8),
                        child: pw.Text('Reason / Notes',
                            style: pw.TextStyle(color: PdfColors.white, fontWeight: pw.FontWeight.bold)),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(8),
                        child: pw.Text('Amount ($currency)',
                            style: pw.TextStyle(color: PdfColors.white, fontWeight: pw.FontWeight.bold),
                            textAlign: pw.TextAlign.right),
                      ),
                    ],
                  ),
                  pw.TableRow(children: [
                    pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text('Monthly Deductions')),
                    pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text(record.deductionReason)),
                    pw.Padding(
                        padding: const pw.EdgeInsets.all(8),
                        child: pw.Text(record.deductions.toStringAsFixed(2), textAlign: pw.TextAlign.right)),
                  ]),
                ],
              ),
              pw.SizedBox(height: 20),

              // Summary Box
              pw.Container(
                padding: const pw.EdgeInsets.all(16),
                decoration: pw.BoxDecoration(
                  color: darkBg,
                  borderRadius: pw.BorderRadius.circular(8),
                  border: pw.Border.all(color: primaryColor, width: 1.5),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text('Net Payable Salary',
                            style: pw.TextStyle(
                                fontSize: 16, fontWeight: pw.FontWeight.bold, color: primaryColor)),
                        pw.Text('Basic + Bonus + Overtime - Deductions',
                            style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
                      ],
                    ),
                    pw.Text(
                      '${record.net.toStringAsFixed(2)} $currency',
                      style: pw.TextStyle(
                        fontSize: 22,
                        fontWeight: pw.FontWeight.bold,
                        color: primaryColor,
                      ),
                    ),
                  ],
                ),
              ),

              pw.Spacer(),
              pw.Divider(color: lightGrey),
              pw.SizedBox(height: 6),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('This is a computer-generated payslip and does not require a physical signature.',
                      style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600)),
                  pw.Text('EMS Confidential',
                      style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold, color: primaryColor)),
                ],
              ),
            ],
          );
        },
      ),
    );

    return pdf;
  }

  static Future<void> viewPayslip(
    BuildContext context,
    PayrollRecord record, {
    required String employeeName,
    required String employeeCode,
    required String jobTitle,
    required String department,
    required String currency,
  }) async {
    final pdf = await buildPdf(
      record: record,
      employeeName: employeeName,
      employeeCode: employeeCode,
      jobTitle: jobTitle,
      department: department,
      currency: currency,
    );

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
      name: 'Payslip_${record.period}_$employeeName.pdf',
    );
  }

  static Future<void> downloadPayslip(
    BuildContext context,
    PayrollRecord record, {
    required String employeeName,
    required String employeeCode,
    required String jobTitle,
    required String department,
    required String currency,
  }) async {
    try {
      final pdf = await buildPdf(
        record: record,
        employeeName: employeeName,
        employeeCode: employeeCode,
        jobTitle: jobTitle,
        department: department,
        currency: currency,
      );
      final bytes = await pdf.save();

      Directory? dir;
      if (Platform.isAndroid) {
        dir = await getExternalStorageDirectory();
      } else {
        dir = await getApplicationDocumentsDirectory();
      }

      final fileName = 'Payslip_${record.period}.pdf';
      final file = File('${dir?.path}/$fileName');
      await file.writeAsBytes(bytes);

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Payslip downloaded successfully: ${file.path}'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }

      await Printing.sharePdf(bytes: bytes, filename: fileName);
    } catch (e) {
      debugPrint('Error downloading payslip: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not download PDF: $e'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }
}
