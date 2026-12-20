import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../services/rate_service.dart';

class CurrencyTrendChart extends StatefulWidget {
  const CurrencyTrendChart({super.key, required this.base, required this.target});

  final String base;
  final String target;

  @override
  State<CurrencyTrendChart> createState() => _CurrencyTrendChartState();
}

class _CurrencyTrendChartState extends State<CurrencyTrendChart> {
  final _rates = RateService();
  static const _ranges = <String>['1D', '5D', '1M', '1Y', '5Y', 'Max'];
  String _range = '1M';
  Map<DateTime, double> _values = {};
  bool _loading = false;
  int _request = 0;

  @override
  void initState() { super.initState(); _load(); }

  @override
  void didUpdateWidget(covariant CurrencyTrendChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.base != widget.base || oldWidget.target != widget.target) _load();
  }

  Future<void> _load() async {
    final request = ++_request;
    setState(() => _loading = true);
    final now = DateTime.now();
    final start = switch (_range) {
      '1D' => now.subtract(const Duration(days: 1)),
      '5D' => now.subtract(const Duration(days: 5)),
      '1Y' => DateTime(now.year - 1, now.month, now.day),
      '5Y' => DateTime(now.year - 5, now.month, now.day),
      'Max' => DateTime(1999),
      _ => DateTime(now.year, now.month - 1, now.day),
    };
    try {
      final values = await _rates.fetchTimeSeries(widget.base, widget.target, RateDateRange(start, now));
      if (mounted && request == _request) setState(() => _values = values);
    } catch (_) {
      if (mounted && request == _request) setState(() => _values = {});
    } finally {
      if (mounted && request == _request) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final entries = _values.entries.toList()..sort((a, b) => a.key.compareTo(b.key));
    final dark = Theme.of(context).brightness == Brightness.dark;
    final foreground = dark ? Colors.white : Colors.black87;
    final line = dark ? const Color(0xFF79C995) : Colors.green.shade700;
    final low = entries.isEmpty ? 0.0 : entries.map((e) => e.value).reduce((a, b) => a < b ? a : b);
    final high = entries.isEmpty ? 1.0 : entries.map((e) => e.value).reduce((a, b) => a > b ? a : b);
    final padding = (high - low) * 0.15;

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SegmentedButton<String>(
          showSelectedIcon: false,
          segments: _ranges.map((range) => ButtonSegment(value: range, label: Text(range))).toList(),
          selected: {_range},
          onSelectionChanged: (selection) { setState(() => _range = selection.first); _load(); },
        ),
      ),
      const SizedBox(height: 14),
      SizedBox(
        height: 230,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : entries.isEmpty
                ? const Center(child: Text('Rate trend unavailable'))
                : LineChart(LineChartData(
                    minY: low - (padding == 0 ? low.abs() * .01 : padding),
                    maxY: high + (padding == 0 ? high.abs() * .01 : padding),
                    gridData: FlGridData(show: true, drawVerticalLine: false, getDrawingHorizontalLine: (_) => FlLine(color: foreground.withValues(alpha: .12))),
                    borderData: FlBorderData(show: false),
                    titlesData: FlTitlesData(
                      topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 48, getTitlesWidget: (value, meta) => Text(value.toStringAsFixed(2), style: TextStyle(color: foreground, fontSize: 10)))),
                      bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 24, interval: (entries.length / 3).ceilToDouble().clamp(1, double.infinity), getTitlesWidget: (value, meta) {
                        final i = value.toInt();
                        if (i < 0 || i >= entries.length) return const SizedBox.shrink();
                        return Text(DateFormat.MMMd().format(entries[i].key), style: TextStyle(color: foreground, fontSize: 10));
                      })),
                    ),
                    lineTouchData: LineTouchData(touchTooltipData: LineTouchTooltipData(getTooltipItems: (spots) => spots.map((spot) {
                      final entry = entries[spot.x.toInt()];
                      return LineTooltipItem('${entry.value.toStringAsFixed(4)}\n${DateFormat.MMMd().format(entry.key)}', TextStyle(color: foreground, fontWeight: FontWeight.w600));
                    }).toList())),
                    lineBarsData: [LineChartBarData(
                      spots: List.generate(entries.length, (i) => FlSpot(i.toDouble(), entries[i].value)),
                      isCurved: true, color: line, barWidth: 2.5,
                      dotData: FlDotData(show: entries.length == 1),
                      belowBarData: BarAreaData(show: true, color: line.withValues(alpha: .08)),
                    )],
                  )),
      ),
    ]);
  }
}
