import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import 'package:presentia/core/theme/app_colors.dart';
import 'package:presentia/core/theme/app_theme.dart';
import 'package:presentia/data/mock_data.dart';
import 'package:presentia/screens/admin/admin_app_bar.dart';

/// Écran 5 : Statistiques (graphique en barres des absences par module).
/// Semaine 1 : données factices (MockData.absencesParModule).
/// Semaine 2 : statistiques calculées depuis Firestore.
class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  String _groupeId = MockData.groupes.first.id;

  Widget _carteResume(String titre, String valeur, IconData icone) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.primary.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(AppTheme.radius),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icone, color: AppColors.primary),
            const SizedBox(height: 8),
            Text(
              valeur,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: AppColors.primaryDark,
              ),
            ),
            Text(titre,
                style:
                    const TextStyle(fontSize: 12, color: AppColors.neutral)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final modules = MockData.modules;
    final donnees =
        MockData.absencesParModule[_groupeId] ?? const <String, int>{};
    final valeurs = [for (final m in modules) donnees[m.id] ?? 0];

    final total = valeurs.fold<int>(0, (a, b) => a + b);
    final maxValeur = valeurs.fold<int>(0, (a, b) => a > b ? a : b);
    final maxY =
        (((maxValeur * 1.2) / 10).ceil() * 10).clamp(10, 1000).toDouble();
    final indexMax = maxValeur == 0 ? -1 : valeurs.indexOf(maxValeur);

    return Scaffold(
      appBar: const AdminAppBar(
  title: 'Statistiques',
  subtitle: 'Absences par module',
  showBackButton: false,
  showLogout: true,
),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            DropdownButtonFormField<String>(
              initialValue: _groupeId,
              decoration: const InputDecoration(
                labelText: 'Groupe',
                prefixIcon: Icon(Icons.groups_outlined),
              ),
              items: [
                for (final g in MockData.groupes)
                  DropdownMenuItem(value: g.id, child: Text('Groupe ${g.nom}')),
              ],
              onChanged: (v) {
                if (v != null) setState(() => _groupeId = v);
              },
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                _carteResume('Absences (exemple)', '$total',
                    Icons.event_busy_outlined),
                const SizedBox(width: 12),
                _carteResume(
                  'Module le plus touché',
                  indexMax == -1 ? '—' : 'M${indexMax + 1}',
                  Icons.trending_up,
                ),
              ],
            ),
            const SizedBox(height: 20),
            const Text(
              'Absences par module',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.primaryDark,
              ),
            ),
            const SizedBox(height: 12),
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 20, 16, 12),
                child: SizedBox(
                  height: 240,
                  child: BarChart(
                    BarChartData(
                      maxY: maxY,
                      alignment: BarChartAlignment.spaceAround,
                      borderData: FlBorderData(show: false),
                      gridData: FlGridData(
                        drawVerticalLine: false,
                        horizontalInterval: 10,
                        getDrawingHorizontalLine: (_) => FlLine(
                          color: AppColors.neutral.withValues(alpha: 0.15),
                          strokeWidth: 1,
                        ),
                      ),
                      titlesData: FlTitlesData(
                        topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        leftTitles: const AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 32,
                            interval: 10,
                          ),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            getTitlesWidget: (value, meta) {
                              final i = value.toInt();
                              if (i < 0 || i >= modules.length) {
                                return const SizedBox.shrink();
                              }
                              return SideTitleWidget(
                                meta: meta,
                                child: Text(
                                  'M${i + 1}',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      barGroups: [
                        for (var i = 0; i < valeurs.length; i++)
                          BarChartGroupData(
                            x: i,
                            showingTooltipIndicators:
                                i == indexMax ? [0] : const [],
                            barRods: [
                              BarChartRodData(
                                toY: valeurs[i].toDouble(),
                                color: i == indexMax
                                    ? AppColors.absent
                                    : AppColors.primary,
                                width: 26,
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(8),
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Légende',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.primaryDark,
              ),
            ),
            const SizedBox(height: 8),
            for (var i = 0; i < modules.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: [
                    Container(
                      width: 32,
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'M${i + 1}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        modules[i].nom,
                        style: const TextStyle(color: AppColors.neutral),
                      ),
                    ),
                    Text('${valeurs[i]}',
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}