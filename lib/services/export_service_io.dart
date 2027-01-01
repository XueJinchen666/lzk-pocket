import 'dart:convert';
import 'dart:io';

import 'package:excel/excel.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../data/models.dart';

String _date(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
String _time(DateTime d) =>
    '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
String _money(double v) => v.toStringAsFixed(2);

Future<void> _share(String path, String mime, String text) async {
  await SharePlus.instance.share(
    ShareParams(
      files: [XFile(path, mimeType: mime)],
      text: text,
    ),
  );
}

/// 导出所选记录到 Excel，并交给系统分享。
Future<void> exportRecordsToExcel(
  List<MoneyRecord> records, {
  bool includePhotos = true,
}) async {
  final excel = Excel.createExcel();
  final sheet = excel['账单'];
  if (excel.sheets.containsKey('Sheet1')) excel.delete('Sheet1');
  sheet.appendRow([
    TextCellValue('日期'),
    TextCellValue('时间'),
    TextCellValue('类型'),
    TextCellValue('分类'),
    TextCellValue('金额'),
    TextCellValue('备注'),
    TextCellValue('地点'),
    TextCellValue('照片'),
  ]);
  for (final r in records) {
    sheet.appendRow([
      TextCellValue(_date(r.createdAt)),
      TextCellValue(_time(r.createdAt)),
      TextCellValue(r.type.label),
      TextCellValue(r.category),
      DoubleCellValue(r.isIncome ? r.amount : -r.amount),
      TextCellValue(r.note),
      TextCellValue(r.location),
      TextCellValue(
        includePhotos && r.photoBase64.isNotEmpty
            ? (r.photoName.isEmpty ? '有照片' : r.photoName)
            : '',
      ),
    ]);
  }
  final bytes = excel.encode();
  if (bytes == null) throw StateError('无法生成表格');
  final dir = await getTemporaryDirectory();
  final stamp = DateTime.now().millisecondsSinceEpoch;
  final file = File('${dir.path}/小金库账单_$stamp.xlsx');
  await file.writeAsBytes(bytes, flush: true);
  await _share(
    file.path,
    'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
    '小金库账单',
  );
}

/// 导出所选记录到 PDF（内嵌中文字体与照片），并交给系统分享。
Future<void> exportRecordsToPdf(
  List<MoneyRecord> records, {
  bool includePhotos = true,
}) async {
  final fontData = await rootBundle.load('assets/fonts/NotoSansSC-VF.ttf');
  final font = pw.Font.ttf(fontData);
  final doc = pw.Document();
  final income = records
      .where((r) => r.isIncome)
      .fold<double>(0, (s, r) => s + r.amount);
  final expense = records
      .where((r) => !r.isIncome)
      .fold<double>(0, (s, r) => s + r.amount);
  final rows = [
    for (final r in records)
      [
        _date(r.createdAt),
        _time(r.createdAt),
        r.type.label,
        r.category,
        _money(r.amount),
        r.note,
        r.location,
        includePhotos && r.photoBase64.isNotEmpty ? '有' : '',
      ],
  ];
  final photos = includePhotos
      ? records.where((r) => r.photoBase64.isNotEmpty).take(12).toList()
      : const <MoneyRecord>[];
  final chunks = <List<List<String>>>[];
  for (var i = 0; i < rows.length; i += 18) {
    chunks.add(rows.sublist(i, i + 18 > rows.length ? rows.length : i + 18));
  }
  if (chunks.isEmpty) chunks.add(const []);
  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(26),
      theme: pw.ThemeData.withFont(base: font, bold: font),
      build: (context) => [
        pw.Text(
          '小金库账单',
          style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 6),
        pw.Text(
          '共 ${records.length} 笔  收入 ¥${_money(income)}  支出 ¥${_money(expense)}',
        ),
        pw.SizedBox(height: 12),
        for (final chunk in chunks) ...[
          pw.TableHelper.fromTextArray(
            headers: const ['日期', '时间', '类型', '分类', '金额', '备注', '地点', '照片'],
            data: chunk,
            cellStyle: const pw.TextStyle(fontSize: 8),
            headerStyle: pw.TextStyle(
              fontSize: 8.5,
              fontWeight: pw.FontWeight.bold,
            ),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
            cellAlignment: pw.Alignment.centerLeft,
          ),
          pw.SizedBox(height: 10),
        ],
        if (photos.isNotEmpty) ...[
          pw.Text(
            '照片',
            style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 6),
          pw.Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final r in photos)
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Image(
                      pw.MemoryImage(base64Decode(r.photoBase64)),
                      width: 105,
                      height: 105,
                      fit: pw.BoxFit.cover,
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      '${_date(r.createdAt)} ${r.category}',
                      style: const pw.TextStyle(fontSize: 8),
                    ),
                  ],
                ),
            ],
          ),
        ],
      ],
    ),
  );
  final bytes = await doc.save();
  final dir = await getTemporaryDirectory();
  final stamp = DateTime.now().millisecondsSinceEpoch;
  final file = File('${dir.path}/小金库账单_$stamp.pdf');
  await file.writeAsBytes(bytes, flush: true);
  await _share(file.path, 'application/pdf', '小金库账单');
}
