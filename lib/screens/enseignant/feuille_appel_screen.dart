import 'package:flutter/material.dart';

class FeuilleAppelScreen extends StatelessWidget {
  const FeuilleAppelScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Feuille d\'appel')),
      body: const Center(child: Text('À compléter par P3')),
    );
  }
}
