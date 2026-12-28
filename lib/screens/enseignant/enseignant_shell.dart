import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:presentia/core/routes/app_routes.dart';

/// Espace enseignant : barre du bas et un navigateur par onglet.
class EnseignantShell extends StatefulWidget {
  const EnseignantShell({super.key});
  @override
  State<EnseignantShell> createState() => _EnseignantShellState();
}

class _EnseignantShellState extends State<EnseignantShell> {
  int _index = 0;
  final _cles = [GlobalKey<NavigatorState>(), GlobalKey<NavigatorState>()];
  static const _racines = [AppRoutes.seances, AppRoutes.reclamations];

  Route<dynamic>? _route(RouteSettings settings) {
    final builder = AppRoutes.routes[settings.name];
    if (builder == null) return null;
    return MaterialPageRoute(builder: builder, settings: settings);
  }

  Widget _onglet(int i, IconData icone, String texte) {
    final actif = i == _index;
    final couleur = actif ? const Color(0xFF5B21B6) : const Color(0xFF7C6A9F);
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          if (actif) {
            _cles[i].currentState?.popUntil((r) => r.isFirst);
          } else {
            setState(() => _index = i);
          }
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: actif ? const Color(0xFFEDE9FE) : Colors.transparent,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            AnimatedScale(
              scale: actif ? 1.15 : 1,
              duration: const Duration(milliseconds: 300),
              child: Icon(icone, color: couleur),
            ),
            const SizedBox(height: 4),
            Text(texte,
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: couleur)),
            const SizedBox(height: 4),
            CircleAvatar(
                radius: 3,
                backgroundColor: actif ? couleur : Colors.transparent),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        final nav = _cles[_index].currentState;
        if (nav != null && nav.canPop()) {
          nav.pop();
        } else if (_index != 0) {
          setState(() => _index = 0);
        } else {
          SystemNavigator.pop();
        }
      },
      child: Scaffold(
        body: IndexedStack(index: _index, children: [
          for (var i = 0; i < 2; i++)
            Navigator(
              key: _cles[i],
              onGenerateInitialRoutes: (nav, nom) =>
                  [_route(RouteSettings(name: _racines[i]))!],
              onGenerateRoute: _route,
            ),
        ]),
        bottomNavigationBar: Material(
          color: Colors.white,
          elevation: 8,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
              child: Row(children: [
                _onglet(0, Icons.calendar_month_outlined, 'Mes séances'),
                const SizedBox(width: 8),
                _onglet(1, Icons.inbox_outlined, 'Réclamations'),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}