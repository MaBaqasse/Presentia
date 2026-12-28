import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:presentia/core/routes/app_routes.dart';
import 'package:presentia/core/widgets/carte_compte.dart';
import 'package:presentia/screens/enseignant/design_p3.dart';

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
        bottomNavigationBar: BarreNav(
          index: _index,
          onChanged: (i) {
            if (i == 2) {
              montrerCompte(context);
            } else if (i == _index) {
              _cles[i].currentState?.popUntil((r) => r.isFirst);
            } else {
              setState(() => _index = i);
            }
          },
          onglets: const [
            Onglet(Icons.home_outlined, 'Mes séances'),
            Onglet(Icons.mail_outline, 'Réclamations'),
            Onglet(Icons.person_outline, 'Mon compte'),
          ],
        ),
      ),
    );
  }
}
