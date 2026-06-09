import 'package:second_project/features/views.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'package:flutter/material.dart';
import 'package:second_project/features/views.dart';

class PolitikaKonfScreen extends StatelessWidget {
  const PolitikaKonfScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(AppConfig.tr("pr_conf"), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.green,
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(20.0),
        child: Text(
          // Сюда передаешь ключ перевода всей политики из JSON файла
          AppConfig.tr("pr_conf"),
          style: TextStyle(
            fontSize: 15,
            height: 1.6, // Приятный межстрочный интервал
            color: theme.textTheme.bodyLarge?.color?.withOpacity(0.9),
          ),
        ),
      ),
    );
  }
}