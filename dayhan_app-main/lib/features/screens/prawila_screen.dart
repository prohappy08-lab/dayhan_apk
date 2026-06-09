import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:second_project/features/views.dart';

class PrawilaScreen extends StatelessWidget {
  const PrawilaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          AppConfig.tr("prawila"), // Наш ключ перевода "Правила" / "Düzgünnama"
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.green,
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(20.0),
        child: Text(
          // Ключ для полного текста правил в JSON
          AppConfig.tr("prawila"),
          style: TextStyle(
            fontSize: 15,
            height: 1.6,
            color: theme.textTheme.bodyLarge?.color?.withOpacity(0.9),
          ),
        ),
      ),
    );
  }
}