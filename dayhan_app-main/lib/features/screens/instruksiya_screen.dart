
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:second_project/features/views.dart';

class InstrukciyaScreen extends StatelessWidget {
  const InstrukciyaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          AppConfig.tr("komek"), // Твой ключ перевода "Помощник" / "Kömekçi"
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
          // Ключ для текста помощи в JSON
          AppConfig.tr("komek"),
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