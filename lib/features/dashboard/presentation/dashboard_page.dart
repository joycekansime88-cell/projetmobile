import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/theme.dart';
import '../../../core/utils/currency_utils.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/widgets/stat_card.dart';
import '../../../core/widgets/status_chip.dart';
import '../../shell/app_providers.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final stats = state.dashboard;

    return Scaffold(
      appBar: AppBar(
        title: Text(state.settings.pizzeriaName),
        actions: [
          IconButton(
            tooltip: 'Actualiser',
            onPressed: () => state.refreshDashboard(),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: state.loading && stats == null
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: state.refreshAll,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text(
                    'Tableau de bord',
                    style: Theme.of(context).textTheme.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Données calculées depuis SQLite — ${AppDateUtils.formatDate(DateTime.now())}',
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                        colors: [AppColors.primary, AppColors.primaryDark],
                      ),
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Bienvenue dans votre espace',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                state.settings.pizzeriaName,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'Pilotez votre activité en un clin d’œil.',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Container(
                          width: 58,
                          height: 58,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: const Icon(
                            Icons.storefront_outlined,
                            color: Colors.white,
                            size: 30,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final cross = constraints.maxWidth > 900
                          ? 3
                          : constraints.maxWidth > 600
                          ? 2
                          : 1;
                      return GridView.count(
                        crossAxisCount: cross,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        childAspectRatio: 2.4,
                        children: [
                          StatCard(
                            title: "CA du jour",
                            value: CurrencyUtils.format(
                              stats?.todayRevenue ?? 0,
                              currency: state.settings.currency,
                            ),
                            icon: Icons.payments_outlined,
                            color: AppColors.primary,
                          ),
                          StatCard(
                            title: 'Commandes du jour',
                            value: '${stats?.totalOrders ?? 0}',
                            icon: Icons.receipt_long,
                            color: AppColors.secondary,
                            onTap: () => context.go('/orders'),
                          ),
                          StatCard(
                            title: 'En cours',
                            value: '${stats?.pendingOrders ?? 0}',
                            icon: Icons.hourglass_top,
                            color: AppColors.warning,
                            onTap: () => context.go('/kitchen'),
                          ),
                          StatCard(
                            title: 'Terminées',
                            value: '${stats?.completedOrders ?? 0}',
                            icon: Icons.check_circle_outline,
                            color: AppColors.success,
                          ),
                          StatCard(
                            title: 'Pizzas dispo',
                            value: '${stats?.availableProducts ?? 0}',
                            icon: Icons.local_pizza,
                            color: Colors.teal,
                            onTap: () => context.go('/products'),
                          ),
                          StatCard(
                            title: 'Ruptures stock',
                            value: '${stats?.lowStockCount ?? 0}',
                            icon: Icons.warning_amber,
                            color: AppColors.danger,
                            onTap: () => context.go('/inventory'),
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilledButton.icon(
                        onPressed: () => context.go('/pos'),
                        icon: const Icon(Icons.point_of_sale),
                        label: const Text('Nouvelle commande'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => context.go('/products'),
                        icon: const Icon(Icons.local_pizza_outlined),
                        label: const Text('Catalogue'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => context.go('/reports'),
                        icon: const Icon(Icons.bar_chart),
                        label: const Text('Rapports'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Ventes des 7 derniers jours',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            height: 200,
                            child: _SalesChart(
                              labels:
                                  stats?.dailySales
                                      .map((e) => e.label)
                                      .toList() ??
                                  [],
                              values:
                                  stats?.dailySales
                                      .map((e) => e.amount.toDouble())
                                      .toList() ??
                                  [],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Ventes mensuelles',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            height: 200,
                            child: _SalesChart(
                              labels:
                                  stats?.monthlySales
                                      .map((e) => e.label)
                                      .toList() ??
                                  [],
                              values:
                                  stats?.monthlySales
                                      .map((e) => e.amount.toDouble())
                                      .toList() ??
                                  [],
                              color: AppColors.secondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  'Dernières commandes',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                              ),
                              TextButton(
                                onPressed: () => context.go('/orders'),
                                child: const Text('Voir tout'),
                              ),
                            ],
                          ),
                          const Divider(),
                          if ((stats?.recentOrders ?? []).isEmpty)
                            const Padding(
                              padding: EdgeInsets.all(12),
                              child: Text('Aucune commande pour le moment.'),
                            )
                          else
                            ...stats!.recentOrders.map(
                              (o) => ListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(o.orderNumber),
                                subtitle: Text(
                                  '${o.customerName ?? 'Client passage'} • ${AppDateUtils.format(AppDateUtils.tryParse(o.createdAt) ?? DateTime.now())}',
                                ),
                                trailing: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      CurrencyUtils.format(
                                        o.total,
                                        currency: state.settings.currency,
                                      ),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    StatusChip(status: o.status),
                                  ],
                                ),
                                onTap: () => context.push('/orders/${o.id}'),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class _SalesChart extends StatelessWidget {
  final List<String> labels;
  final List<double> values;
  final Color color;

  const _SalesChart({
    required this.labels,
    required this.values,
    this.color = AppColors.primary,
  });

  @override
  Widget build(BuildContext context) {
    if (values.isEmpty) {
      return const Center(child: Text('Pas encore de données'));
    }
    final maxY = values.fold<double>(0, (m, v) => v > m ? v : m);
    return BarChart(
      BarChartData(
        maxY: maxY == 0 ? 1000 : maxY * 1.2,
        gridData: const FlGridData(show: false),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          leftTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                final i = value.toInt();
                if (i < 0 || i >= labels.length) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(labels[i], style: const TextStyle(fontSize: 10)),
                );
              },
            ),
          ),
        ),
        barGroups: List.generate(
          values.length,
          (i) => BarChartGroupData(
            x: i,
            barRods: [
              BarChartRodData(
                toY: values[i],
                color: color,
                width: 16,
                borderRadius: BorderRadius.circular(6),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
