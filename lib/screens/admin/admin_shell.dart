import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:presentia/core/routes/app_routes.dart';
import 'package:presentia/screens/admin/affectations_screen.dart';
import 'package:presentia/screens/admin/compte_form_screen.dart';
import 'package:presentia/screens/admin/comptes_screen.dart';
import 'package:presentia/screens/admin/stats_screen.dart';

/// Coque de l'espace administrateur, comme WhatsApp ou Facebook :
/// la barre du bas reste fixe sur toutes les pages. Chaque onglet a son
/// propre navigateur, donc le formulaire de compte s'ouvre dans l'onglet
/// Comptes, sous la barre, sans la cacher.
///
/// Bouton Retour d'Android (voir [_retour]) :
/// 1. ferme l'écran ouvert dans l'onglet courant ;
/// 2. sinon, revient au premier onglet (Comptes) ;
/// 3. sinon, quitte l'application.
class AdminShell extends StatefulWidget {
  const AdminShell({super.key});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _index = 0;

  final List<GlobalKey<NavigatorState>> _navigateurs = [
    GlobalKey<NavigatorState>(),
    GlobalKey<NavigatorState>(),
    GlobalKey<NavigatorState>(),
  ];

  Widget _racine(int i) {
    switch (i) {
      case 0:
        return const ComptesScreen();
      case 1:
        return const AffectationsScreen();
      default:
        return const StatsScreen();
    }
  }

  Route<dynamic> _route(RouteSettings settings, int i) {
    if (settings.name == AppRoutes.compteForm) {
      return MaterialPageRoute(
        settings: settings, // transmet les arguments à l'écran
        builder: (_) => const CompteFormScreen(),
      );
    }
    return MaterialPageRoute(
      settings: settings,
      builder: (_) => _racine(i),
    );
  }

  void _choisir(int i) {
    if (i == _index) {
      // Toucher l'onglet déjà actif revient à sa page principale.
      _navigateurs[i].currentState?.popUntil((r) => r.isFirst);
    } else {
      setState(() => _index = i);
    }
  }

  /// Gère le bouton Retour d'Android.
  void _retour() {
    final nav = _navigateurs[_index].currentState;
    if (nav != null && nav.canPop()) {
      nav.pop(); // 1. ferme l'écran ouvert dans l'onglet
    } else if (_index != 0) {
      setState(() => _index = 0); // 2. revient au premier onglet
    } else {
      SystemNavigator.pop(); // 3. quitte l'application
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _retour();
      },
      child: Scaffold(
        body: IndexedStack(
          index: _index,
          children: [
            for (var i = 0; i < 3; i++)
              Navigator(
                key: _navigateurs[i],
                onGenerateRoute: (settings) => _route(settings, i),
              ),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: _choisir,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.people_outline),
              selectedIcon: Icon(Icons.people),
              label: 'Comptes',
            ),
            NavigationDestination(
              icon: Icon(Icons.assignment_ind_outlined),
              selectedIcon: Icon(Icons.assignment_ind),
              label: 'Affectations',
            ),
            NavigationDestination(
              icon: Icon(Icons.bar_chart_outlined),
              selectedIcon: Icon(Icons.bar_chart),
              label: 'Statistiques',
            ),
          ],
        ),
      ),
    );
  }
}