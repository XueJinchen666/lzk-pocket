import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/format.dart';
import '../core/theme.dart';
import 'widgets/common.dart';
import 'widgets/soft_card.dart';

const _paper = Color(0xFFF5F1E8);

/// 复利计算器：只做数学演示，不连接任何理财产品。
class CompoundPage extends StatefulWidget {
  CompoundPage({super.key});

  @override
  State<CompoundPage> createState() => _CompoundPageState();
}

class _CompoundPageState extends State<CompoundPage> {
  final _principal = TextEditingController(text: '1000');
  final _monthly = TextEditingController(text: '200');
  final _rate = TextEditingController(text: '3.5');
  final _years = TextEditingController(text: '5');
  String? _error;
  double? _finalAmount;
  double? _totalPrincipal;
  double? _totalInterest;

  @override
  void initState() {
    super.initState();
    _calculate();
  }

  @override
  void dispose() {
    _principal.dispose();
    _monthly.dispose();
    _rate.dispose();
    _years.dispose();
    super.dispose();
  }

  double _value(TextEditingController c) =>
      double.tryParse(c.text.trim().replaceAll(',', '')) ?? 0;

  void _calculate() {
    final principal = _value(_principal);
    final monthly = _value(_monthly);
    final rate = _value(_rate);
    final years = _value(_years);
    if (principal < 0 || monthly < 0 || rate < 0 || years <= 0) {
      setState(() {
        _error = '请填写大于 0 的年限，其他数字不能为负';
        _finalAmount = null;
      });
      return;
    }
    if (years > 60 || rate > 100 || principal > 1e12 || monthly > 1e12) {
      setState(() {
        _error = '年限最多 60 年，年化收益率最多 100%';
        _finalAmount = null;
      });
      return;
    }
    final months = (years * 12).round();
    final r = rate / 100 / 12;
    final growth = r == 0 ? 1.0 : math.pow(1 + r, months).toDouble();
    final fromPrincipal = principal * growth;
    final fromMonthly = r == 0
        ? monthly * months
        : monthly * ((growth - 1) / r);
    final total = fromPrincipal + fromMonthly;
    setState(() {
      _error = null;
      _finalAmount = total;
      _totalPrincipal = principal + monthly * months;
      _totalInterest = total - _totalPrincipal!;
    });
  }

  Widget _input(
    String label,
    String hint,
    TextEditingController controller, {
    String? suffix,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [
          FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
        ],
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          suffixText: suffix,
        ),
        onChanged: (_) => _calculate(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('复利计算器')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 30),
        children: [
          PageHeader(
            title: '慢慢滚雪球',
            subtitle: '按每月复利估算，看看时间和坚持的力量',
            padding: EdgeInsets.only(bottom: 16),
          ),
          SoftCard(
            child: Column(
              children: [
                _input('一开始有的钱', '例如 1000', _principal, suffix: '元'),
                _input('之后每月再放', '例如 200', _monthly, suffix: '元'),
                _input('估算年化收益率', '例如 3.5', _rate, suffix: '%'),
                _input('坚持多久', '例如 5', _years, suffix: '年'),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                _error!,
                style: TextStyle(color: AppColors.red, fontSize: 13),
              ),
            ),
          SoftCard(
            color: const Color(0xFF12201F),
            borderColor: const Color(0xFF12201F),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '到期大概会有',
                  style: TextStyle(fontSize: 12.5, color: _paper.withValues(alpha: 0.65)),
                ),
                const SizedBox(height: 8),
                Text(
                  _finalAmount == null
                      ? '—'
                      : yuanRaw(_finalAmount!),
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w800,
                    color: _paper,
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '自己投入的本金',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: _paper.withValues(alpha: 0.6),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _totalPrincipal == null
                                ? '—'
                                : yuanRaw(_totalPrincipal!),
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: _paper,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '估算的复利收益',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: _paper.withValues(alpha: 0.6),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _totalInterest == null
                                ? '—'
                                : yuanRaw(_totalInterest!),
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: _paper,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text(
            '按每月复利、每月末追加投入估算；实际收益会有波动，也可能亏损。这里只是数学演示，不推荐任何理财产品。',
            style: TextStyle(fontSize: 12, color: AppColors.hint, height: 1.55),
          ),
        ],
      ),
    );
  }
}
