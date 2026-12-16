import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../models/ielts_session.dart';
import '../models/interview_session.dart';
import '../utils/ielts_band_calculator.dart';
import '../utils/text_utils.dart';

/// Builds the "My Progress" PDF report (history + chart summary).
class PdfReportService {
  PdfReportService._();

  static final PdfColor _blue = PdfColor.fromHex('#1E3A8A');
  static final PdfColor _violet = PdfColor.fromHex('#7C3AED');
  static final PdfColor _grey = PdfColor.fromHex('#64748B');

  static Future<Uint8List> buildHistoryReport({
    required String userName,
    required List<InterviewSession> interviews,
    required List<IeltsSession> ielts,
  }) async {
    final doc = pw.Document(title: 'Interview Ready - Progress Report', author: 'Interview Ready');

    // Oldest first, so the chart reads from left to right.
    final chrono = [...interviews]
      ..sort((a, b) => (a.timestamp ?? DateTime(2000)).compareTo(b.timestamp ?? DateTime(2000)));
    final scores = chrono.map((e) => e.overall).toList();
    final avg = scores.isEmpty ? 0.0 : scores.reduce((a, b) => a + b) / scores.length;
    final best = scores.isEmpty ? 0.0 : scores.reduce((a, b) => a > b ? a : b);
    final change = scores.length < 2 ? 0.0 : scores.last - scores.first;
    final latest = chrono.length > 12 ? chrono.sublist(chrono.length - 12) : chrono;

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        header: (ctx) => pw.Container(
          padding: const pw.EdgeInsets.only(bottom: 8),
          decoration: pw.BoxDecoration(
            border: pw.Border(bottom: pw.BorderSide(color: _blue, width: 1.5)),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text('Interview Ready',
                  style: pw.TextStyle(
                      fontSize: 18, fontWeight: pw.FontWeight.bold, color: _blue)),
              pw.Text('Speak. Practice. Get Hired.',
                  style: pw.TextStyle(fontSize: 10, color: _grey)),
            ],
          ),
        ),
        footer: (ctx) => pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.Text('Page ${ctx.pageNumber} of ${ctx.pagesCount}',
              style: pw.TextStyle(fontSize: 9, color: _grey)),
        ),
        build: (ctx) => [
          pw.SizedBox(height: 14),
          pw.Text('My Progress Report',
              style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold)),
          pw.Text(
            '${userName.isEmpty ? 'Student' : userName}  |  Created ${DateFormat('d MMM yyyy').format(DateTime.now())}',
            style: pw.TextStyle(fontSize: 11, color: _grey),
          ),
          pw.SizedBox(height: 16),
          pw.Row(
            children: [
              _stat('Interviews', '${interviews.length}'),
              _stat('Average score', '${scoreText(avg)}/10'),
              _stat('Best score', '${scoreText(best)}/10'),
              _stat('Change', '${change >= 0 ? '+' : ''}${change.toStringAsFixed(1)}'),
            ],
          ),
          pw.SizedBox(height: 18),
          pw.Text('Score chart (latest ${latest.length} interviews)',
              style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 8),
          if (latest.isEmpty)
            pw.Text('No interviews yet.', style: pw.TextStyle(color: _grey))
          else
            _barChart(latest),
          pw.SizedBox(height: 18),
          pw.Text('Interview history',
              style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 6),
          if (interviews.isEmpty)
            pw.Text('No interviews yet.', style: pw.TextStyle(color: _grey))
          else
            pw.TableHelper.fromTextArray(
              headerStyle: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold, color: PdfColors.white, fontSize: 10),
              headerDecoration: pw.BoxDecoration(color: _blue),
              cellStyle: const pw.TextStyle(fontSize: 10),
              cellAlignment: pw.Alignment.centerLeft,
              headers: ['Date', 'Job', 'Mode', 'Confidence', 'Fluency', 'Knowledge', 'Score'],
              data: [
                for (final e in interviews)
                  [
                    e.timestamp == null ? '-' : fmtDate(e.timestamp!),
                    e.job,
                    _modeLabel(e.mode),
                    scoreText(e.scores['confidence'] ?? 0),
                    scoreText(e.scores['fluency'] ?? 0),
                    scoreText(e.scores['knowledge'] ?? 0),
                    scoreText(e.overall),
                  ],
              ],
            ),
          if (ielts.isNotEmpty) ...[
            pw.SizedBox(height: 18),
            pw.Text('IELTS practice (estimated bands)',
                style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 6),
            pw.TableHelper.fromTextArray(
              headerStyle: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold, color: PdfColors.white, fontSize: 10),
              headerDecoration: pw.BoxDecoration(color: _violet),
              cellStyle: const pw.TextStyle(fontSize: 10),
              cellAlignment: pw.Alignment.centerLeft,
              headers: ['Date', 'Type', 'Mode', 'Listening', 'Reading', 'Writing', 'Speaking', 'Band'],
              data: [
                for (final e in ielts)
                  [
                    e.timestamp == null ? '-' : fmtDate(e.timestamp!),
                    e.testType == 'general' ? 'General' : 'Academic',
                    e.mode == 'full_mock' ? 'Full Mock' : _cap(e.mode),
                    _band(e.moduleScores['listening']),
                    _band(e.moduleScores['reading']),
                    _band(e.moduleScores['writing']),
                    _band(e.moduleScores['speaking']),
                    IeltsBandCalculator.format(e.overallBand),
                  ],
              ],
            ),
            pw.SizedBox(height: 6),
            pw.Text(
              'IELTS bands are practice estimates. Pronunciation is estimated by AI and is not an official score.',
              style: pw.TextStyle(fontSize: 9, color: _grey),
            ),
          ],
        ],
      ),
    );
    return doc.save();
  }

  static Future<void> share(Uint8List bytes) =>
      Printing.sharePdf(bytes: bytes, filename: 'interview-ready-report.pdf');

  static String _cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

  static String _band(double? v) => (v == null || v == 0) ? '-' : IeltsBandCalculator.format(v);

  static String _modeLabel(String m) =>
      m == 'real' ? 'Real Conversation' : (m == 'voice' ? 'Voice' : 'Text');

  static pw.Widget _stat(String label, String value) {
    return pw.Expanded(
      child: pw.Container(
        margin: const pw.EdgeInsets.only(right: 8),
        padding: const pw.EdgeInsets.all(10),
        decoration: pw.BoxDecoration(
          color: PdfColor.fromHex('#EFF6FF'),
          borderRadius: pw.BorderRadius.circular(8),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(label, style: pw.TextStyle(fontSize: 9, color: _grey)),
            pw.SizedBox(height: 2),
            pw.Text(value,
                style: pw.TextStyle(
                    fontSize: 15, fontWeight: pw.FontWeight.bold, color: _blue)),
          ],
        ),
      ),
    );
  }

  /// Simple bar chart drawn with boxes (score 0-10 -> height up to 100 points).
  static pw.Widget _barChart(List<InterviewSession> list) {
    return pw.Container(
      height: 130,
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.end,
        mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
        children: [
          for (final e in list)
            pw.Column(
              mainAxisAlignment: pw.MainAxisAlignment.end,
              children: [
                pw.Text(scoreText(e.overall), style: const pw.TextStyle(fontSize: 8)),
                pw.SizedBox(height: 2),
                pw.Container(
                  width: 22,
                  height: (e.overall.clamp(0, 10) / 10) * 90 + 2,
                  decoration: pw.BoxDecoration(
                    color: _violet,
                    borderRadius: const pw.BorderRadius.vertical(top: pw.Radius.circular(3)),
                  ),
                ),
                pw.SizedBox(height: 3),
                pw.Text(e.timestamp == null ? '' : fmtShortDate(e.timestamp!),
                    style: const pw.TextStyle(fontSize: 7)),
              ],
            ),
        ],
      ),
    );
  }
}
