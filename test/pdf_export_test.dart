import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/widgets.dart' as pw;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('PDF engine can embed the bundled Chinese font', () async {
    final data = await rootBundle.load('assets/fonts/NotoSansSC-VF.ttf');
    final font = pw.Font.ttf(data);
    final doc = pw.Document();
    doc.addPage(
      pw.Page(
        build: (_) => pw.Text(
          '小金库账单 2027-01-01 餐饮 ¥12.50',
          style: pw.TextStyle(font: font),
        ),
      ),
    );
    final bytes = await doc.save();
    expect(bytes.length, greaterThan(1000));
  });
}
