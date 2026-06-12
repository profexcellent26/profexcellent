import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:math_expressions/math_expressions.dart';

import '../../../core/constants/app_colors.dart';

/// Compact draggable calculator for live workspace (basic + scientific).
class CalculatorPanel extends StatefulWidget {
  const CalculatorPanel({
    super.key,
    this.minimized = false,
    this.onMinimizeToggle,
    this.onClose,
  });

  final bool minimized;
  final VoidCallback? onMinimizeToggle;
  final VoidCallback? onClose;

  @override
  State<CalculatorPanel> createState() => _CalculatorPanelState();
}

class _CalculatorPanelState extends State<CalculatorPanel> {
  bool _scientific = true;
  String _expr = '';
  String _display = '0';
  final List<String> _history = [];

  final Parser _parser = Parser();
  final ContextModel _cm = ContextModel();

  void _setExpr(String v) => setState(() {
        _expr = v;
        _tryEval(silent: true);
      });

  void _tryEval({bool silent = false}) {
    if (_expr.trim().isEmpty) {
      _display = '0';
      return;
    }
    try {
      final exp = _parser.parse(_expr);
      final num v = exp.evaluate(EvaluationType.REAL, _cm);
      final d = v.toDouble();
      _display = _fmt(d);
      if (!silent) {
        _history.insert(0, '$_expr = $_display');
        if (_history.length > 5) _history.removeLast();
      }
    } catch (_) {
      _display = silent ? _display : 'Err';
    }
  }

  String _fmt(double v) {
    if (v.isNaN || v.isInfinite) return 'Err';
    if ((v - v.round()).abs() < 1e-9) return '${v.round()}';
    return v.toStringAsFixed(8).replaceFirst(RegExp(r'\.?0+$'), '');
  }

  @override
  Widget build(BuildContext context) {
    if (widget.minimized) {
      return Material(
        color: AppColors.textPrimary,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          onTap: widget.onMinimizeToggle,
          child: const Padding(
            padding: EdgeInsets.all(10),
            child: Icon(Icons.calculate, color: Colors.white, size: 20),
          ),
        ),
      );
    }

    return Material(
      elevation: 8,
      borderRadius: BorderRadius.circular(12),
      color: const Color(0xFF2B2B35),
      child: Container(
        width: 272,
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Text('Calc', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                const Spacer(),
                IconButton(
                  iconSize: 18,
                  color: Colors.white54,
                  icon: const Icon(Icons.minimize),
                  onPressed: widget.onMinimizeToggle,
                ),
                IconButton(
                  iconSize: 18,
                  color: Colors.white54,
                  icon: const Icon(Icons.close),
                  onPressed: widget.onClose,
                ),
              ],
            ),
            if (_history.isNotEmpty)
              SizedBox(
                height: 44,
                child: ListView(
                  children: [
                    for (final h in _history)
                      Text(h, style: TextStyle(fontSize: 11, color: Colors.white.withValues(alpha: 0.45))),
                  ],
                ),
              ),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: Colors.black26, borderRadius: BorderRadius.circular(8)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(_expr, style: TextStyle(fontSize: 12, color: Colors.white.withValues(alpha: 0.5)), maxLines: 2, overflow: TextOverflow.ellipsis),
                  Text(_display, style: const TextStyle(fontSize: 22, color: Colors.white, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
            Row(
              children: [
                FilterChip(
                  label: const Text('Sci'),
                  selected: _scientific,
                  onSelected: (v) => setState(() => _scientific = v),
                ),
              ],
            ),
            _row(['C', '<', '%', '/'], isOp: true),
            _row(['7', '8', '9', '*'], isOp: true),
            _row(['4', '5', '6', '-'], isOp: true),
            _row(['1', '2', '3', '+'], isOp: true),
            _row(['0', '.', '='], wideLast: true),
            if (_scientific) ...[
              _row(['sin(', 'cos(', 'tan(', 'sqrt('], isOp: true),
              _row(['log(', 'ln(', '(', ')'], isOp: true),
              _row(['pi', 'e', '^', '^2'], isOp: true),
            ],
          ],
        ),
      ),
    );
  }

  Widget _row(List<String> keys, {bool isOp = false, bool wideLast = false}) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        children: [
          for (var i = 0; i < keys.length; i++)
            Expanded(
              flex: wideLast && i == keys.length - 1 ? 2 : 1,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: SizedBox(
                  height: 34,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: BorderSide(color: Colors.white.withValues(alpha: 0.15)),
                      padding: EdgeInsets.zero,
                    ),
                    onPressed: () => _key(keys[i]),
                    child: Text(keys[i], style: const TextStyle(fontSize: 12)),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  void _key(String k) {
    if (k == 'C') {
      _setExpr('');
      _display = '0';
      setState(() {});
      return;
    }
    if (k == '<') {
      if (_expr.isEmpty) return;
      _setExpr(_expr.substring(0, _expr.length - 1));
      return;
    }
    if (k == '=') {
      _tryEval(silent: false);
      setState(() {});
      return;
    }
    if (k == 'pi') {
      _setExpr('$_expr${math.pi}');
      return;
    }
    if (k == 'e') {
      _setExpr('$_expr${math.e}');
      return;
    }
    if (k == '^2') {
      _setExpr('($_expr)^2');
      return;
    }
    _setExpr(_expr + k);
  }
}
