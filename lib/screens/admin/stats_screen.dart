import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import 'package:presentia/core/theme/app_colors.dart';
import 'package:presentia/core/theme/app_theme.dart';
import 'package:presentia/core/widgets/chargement_view.dart';
import 'package:presentia/core/widgets/erreur_view.dart';
import 'package:presentia/core/widgets/vide_view.dart';
import 'package:presentia/models/absence.dart';
import 'package:presentia/models/groupe.dart';
import 'package:presentia/models/module.dart';
import 'package:presentia/models/seance.dart';
import 'package:presentia/screens/admin/admin_app_bar.dart';
import 'package:presentia/services/firestore_service.dart';

/// Écran 5 : Statistiques (graphique en barres des absences par module).
/// Semaine 2 : calculées depuis Firestore (séances + absences).
class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  late Future<(List<Groupe>, List<Module>)> _reference;
  // Non finals : « Réessayer » recrée les flux après une erreur.
  late Stream<List<Seance>> _seances;
  late Stream<List<Absence>> _absences;
  String? _groupeId;

  @override
  void initState() {
    super.initState();
    _reference = _charger();
    _seances = FirestoreService.seances();
    _absences = FirestoreService.absences();
  }

  Future<(List<Groupe>, List<Module>)> _charger() async {
    final g = FirestoreService.groupes();
    final m = FirestoreService.modules();
    return (await g, await m);
  }

  /// Absences (statut « absent ») par module, pour un groupe.
  static Map<String, int> _compter(
    List<Seance> seances,
    List<Absence> absences,
    String groupeId,
  ) {
    final moduleDeSeance = {
      for (final s in seances)
        if (s.groupeId == groupeId) s.id: s.moduleId,
    };
    final resultat = <String, int>{};
    for (final a in absences) {
      if (a.statut != StatutAbsence.absent) continue;
      final moduleId = moduleDeSeance[a.seanceId];
      if (moduleId == null) continue; // séance d'un autre groupe
      resultat[moduleId] = (resultat[moduleId] ?? 0) + 1;
    }
    return resultat;
  }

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
    return Scaffold(
      appBar: const AdminAppBar(
        title: 'Statistiques',
        subtitle: 'Absences par module',
        showBackButton: false,
        showLogout: true,
      ),
      body: SafeArea(
        child: FutureBuilder<(List<Groupe>, List<Module>)>(
          future: _reference,
          builder: (context, ref) {
            if (ref.hasError) {
              return ErreurView(
                erreur: ref.error!,
                onRetry: () => setState(() => _reference = _charger()),
              );
            }
            if (!ref.hasData) {
              return const ChargementView();
            }
            final (groupes, modules) = ref.data!;
            if (groupes.isEmpty) {
              return const VideView(
                message: 'Aucun groupe enregistré.',
                icone: Icons.groups_outlined,
              );
            }
            if (modules.isEmpty) {
              return const VideView(
                message: 'Aucun module enregistré.',
                icone: Icons.menu_book_outlined,
              );
            }
            _groupeId ??= groupes.first.id;
            return _contenu(groupes, modules);
          },
        ),
      ),
    );
  }

  Widget _contenu(List<Groupe> groupes, List<Module> modules) {
    return StreamBuilder<List<Seance>>(
      stream: _seances,
      builder: (context, snapSeances) {
        return StreamBuilder<List<Absence>>(
          stream: _absences,
          builder: (context, snapAbsences) {
            final erreur = snapSeances.hasError || snapAbsences.hasError;
            final charge = snapSeances.hasData && snapAbsences.hasData;

            Map<String, int> donnees = const {};
            if (charge) {
              donnees = _compter(
                  snapSeances.data!, snapAbsences.data!, _groupeId!);
            }
            final valeurs = [for (final m in modules) donnees[m.id] ?? 0];
            final total = valeurs.fold<int>(0, (a, b) => a + b);
            final maxValeur = valeurs.fold<int>(0, (a, b) => a > b ? a : b);
            final maxY = (((maxValeur * 1.2) / 10).ceil() * 10)
                .clamp(10, 1000)
                .toDouble();
            final indexMax =
                maxValeur == 0 ? -1 : valeurs.indexOf(maxValeur);

            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                DropdownButtonFormField<String>(
                  initialValue: _groupeId,
                  decoration: const InputDecoration(
                    labelText: 'Groupe',
                    prefixIcon: Icon(Icons.groups_outlined),
                  ),
                  items: [
                    for (final g in groupes)
                      DropdownMenuItem(
                          value: g.id, child: Text('Groupe ${g.nom}')),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _groupeId = v);
                  },
                ),
                const SizedBox(height: 16),
                if (erreur)
                  ErreurView(
                    erreur: (snapSeances.error ?? snapAbsences.error)!,
                    onRetry: () => setState(() {
                      _seances = FirestoreService.seances();
                      _absences = FirestoreService.absences();
                    }),
                  )
                else if (!charge)
                  const Padding(
                    padding: EdgeInsets.all(32),
                    child: ChargementView(),
                  )
                else ...[
                  Row(
                    children: [
                      _carteResume(
                          'Absences', '$total', Icons.event_busy_outlined),
                      const SizedBox(width: 12),
                      _carteResume(
                        'Module le plus touché',
                        indexMax == -1 ? '—' : 'M${indexMax + 1}',
                        Icons.trending_up,
                      ),
                    ],
                  ),
                  if (total == 0) ...[
                    const SizedBox(height: 12),
                    const Text(
                      'Aucune absence enregistrée pour ce groupe.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.neutral),
                    ),
                  ],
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
                  _graphique(modules, valeurs, maxY, indexMax),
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
                    _ligneLegende(i, modules[i].nom, valeurs[i]),
                ],
              ],
            );
          },
        );
      },
    );
  }

  Widget _ligneLegende(int i, String nom, int valeur) {
    return Padding(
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
            child: Text(nom, style: const TextStyle(color: AppColors.neutral)),
          ),
          Text('$valeur', style: const TextStyle(fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }

  Widget _graphique(
      List<Module> modules, List<int> valeurs, double maxY, int indexMax) {
    return Card(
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
                          style: const TextStyle(fontWeight: FontWeight.w600),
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
                    showingTooltipIndicators: i == indexMax ? [0] : const [],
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
    );
  }
}