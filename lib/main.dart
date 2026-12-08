import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:presentia/app.dart';
import 'package:presentia/services/auth_service.dart';

void main() {
  runApp(
    ChangeNotifierProvider(
      create: (_) => AuthService(),
      child: const PresentiaApp(),
    ),
  );
}