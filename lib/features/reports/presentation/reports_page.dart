import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/theme.dart';
import '../../../core/utils/currency_utils.dart';
import '../../../core/utils/date_utils.dart';
import '../../orders/data/order_repository.dart';
import '../../shell/app_providers.dart';

class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key});

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  late DateTime _from;
  late DateTime _to;
  ReportData? _report;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _from = AppDateUtils.startOfWeek(now);
    _to = AppDateUtils.endOfDay(now);
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final report = await context.read<AppState>().ordersRepo.getReport(
          from: _from,
          to: _to,
        );
    setState(() {
      _report = report;
      _loading = false;
    });
  }

  Future<void> _preset(String type) async {
    final now = DateTime.now();
    setState(() {
      switch (type) {
        case 'day':
          _from = AppDateUtils.startOfDay(now);
          _to = AppDateUtils.endOfDay(now);
          break;
        case 'week':
          _from = AppDateUtils.startOfWeek(now);
          _to = AppDateUtils.endOfDay(now);
          break;
        case 'month':
          _from = AppDateUtils.startOfMonth(now);
          _to = AppDateUtils.endOfDay(now);
          break;
      }
    });
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final report = _report;

    return Scaffold(
      appBar: AppBar(title: const Text('Rapports & statistiques')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Wrap(
            spacing: 8,
            children: [
              FilledButton(onPressed: () => _preset('day'), child: const Text('Jour')),
              OutlinedButton(onPressed: () => _preset('week'), child: const Text('Semaine')),
              OutlinedButton(onPressed: () => _preset('month'), child: const Text('Mois')),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Période : ${AppDateUtils.formatDate(_from)} → ${AppDateUtils.formatDate(_to)}',
            style: const TextStyle(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          if (_loading)
            const Center(child: CircularProgressIndicator())
          else if (report != null) ...[
            LayoutBuilder(
              builder: (context, c) {
                final cross = c.maxWidth > 700 ? 2 : 1;
                return GridView.count(
                  crossAxisCount: cross,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  childAspectRatio: 2.6,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  children: [
                    _metric('Chiffre d\'affaires', CurrencyUtils.format(report.revenue, currency: state.settings.currency)),
                    _metric('Commandes', '${report.orderCount}'),
                    _metric('Paiements reçus', CurrencyUtils.format(report.paymentsReceived, currency: state.settings.currency)),
                    _metric('Paiements en attente', CurrencyUtils.format(report.paymentsPending, currency: state.settings.currency)),
                  ],
                );
              },
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Évolution des ventes', style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 220,
                      child: report.chart.isEmpty
                          ? const Center(child: Text('Pas de données'))
                          : LineChart(
                              LineChartData(
                                gridData: const FlGridData(show: false),
                                borderData: FlBorderData(show: false),
                                titlesData: FlTitlesData(
                                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                  leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                  bottomTitles: AxisTitles(
                                    sideTitles: SideTitles(
                                      showTitles: true,
                                      interval: 1,
                                      getTitlesWidget: (v, _) {
                                        final i = v.toInt();
                                        if (i < 0 || i >= report.chart.length) {
                                          return const SizedBox.shrink();
                                        }
                                        if (report.chart.length > 10 && i % 2 != 0) {
                                          return const SizedBox.shrink();
                                        }
                                        return Text(report.chart[i].label, style: const TextStyle(fontSize: 9));
                                      },
                                    ),
                                  ),
                                ),
                                lineBarsData: [
                                  LineChartBarData(
                                    spots: List.generate(
                                      report.chart.length,
                                      (i) => FlSpot(i.toDouble(), report.chart[i].amount.toDouble()),
                                    ),
                                    isCurved: true,
                                    color: AppColors.primary,
                                    barWidth: 3,
                                    dotData: const FlDotData(show: false),
                                  ),
                                ],
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            _productTable('Produits les plus vendus', report.topProducts, state.settings.currency),
            const SizedBox(height: 12),
            _productTable('Produits les moins vendus', report.bottomProducts, state.settings.currency),
          ],
        ],
      ),
    );
  }

  Widget _metric(String title, String value) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(title, style: const TextStyle(color: AppColors.textSecondary)),
            const SizedBox(height: 6),
            Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  Widget _productTable(String title, List<ProductSale> items, String currency) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
            const Divider(),
            if (items.isEmpty)
              const Text('Aucune vente sur la période')
            else
              ...items.map(
                (p) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(p.name),
                  subtitle: Text('${p.quantity} vendu(s)'),
                  trailing: Text(CurrencyUtils.format(p.revenue, currency: currency)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
