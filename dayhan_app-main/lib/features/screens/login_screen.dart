import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:second_project/features/views.dart';
import 'package:url_launcher/url_launcher.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> with WidgetsBindingObserver {
  // Вместо одного контроллера создаем списки для 8 квадратов ввода
  final List<TextEditingController> _controllers = List.generate(8, (_) => TextEditingController());
  final List<FocusNode> _focusNodes = List.generate(8, (_) => FocusNode());

  final ApiService _apiService = ApiService();
  Timer? _timer;
  bool _isLoading = false;
  bool _isCheckingStatus = false;
  String? _pendingSmsPhone;
  String _smsTo = AppConfig.smsRegistrationPhone;
  String _smsText = AppConfig.smsRegistrationText;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  // Функция для сборки всех цифр из квадратов в один полный номер телефона
  String _getFullPhoneNumber() {
    String digits = _controllers.map((c) => c.text).join();
    return '+993$digits';
  }

  Future<void> _sendVerificationSms(String phone) async {
    final cleanPhone = AppConfig.normalizePhone(phone);
    if (cleanPhone.length < 12) return;

    if (AppConfig.isAdmin(cleanPhone) || AppConfig.isOwner(cleanPhone)) {
      _saveUserPhoneAndGoHome(cleanPhone);
      return;
    }

    if (mounted) {
      setState(() => _isLoading = true);
    }

    final existingStatus = await _apiService.checkPhonesAuthStatus(cleanPhone);
    if (!mounted) return;

    if (existingStatus != null && existingStatus['status'] == 'approved') {
      _saveUserPhoneAndGoHome(existingStatus['user_phone'] ?? cleanPhone);
      return;
    }

    final registrationStatus = await _apiService.startSmsRegistration(cleanPhone);
    if (!mounted) return;

    if (registrationStatus == null) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppConfig.tr("error_server"))),
      );
      return;
    }

    if (registrationStatus['status'] == 'approved') {
      _saveUserPhoneAndGoHome(registrationStatus['user_phone'] ?? cleanPhone);
      return;
    }

    if (registrationStatus['status'] == 'rate_limited') {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(registrationStatus['detail']?.toString() ?? AppConfig.tr("error_server"))),
      );
      return;
    }

    final responseSmsTo = AppConfig.normalizePhone(
      registrationStatus['sms_to']?.toString() ?? AppConfig.smsRegistrationPhone,
    );
    final responseSmsText = (registrationStatus['sms_text']?.toString() ?? AppConfig.smsRegistrationText).trim();

    if (mounted) {
      setState(() {
        _pendingSmsPhone = cleanPhone;
        _smsTo = responseSmsTo.isNotEmpty ? responseSmsTo : AppConfig.smsRegistrationPhone;
        _smsText = responseSmsText.isNotEmpty ? responseSmsText : AppConfig.smsRegistrationText;
        _isLoading = true;
      });
    }

    await _launchSms(_smsTo, _smsText);
    _startPolling(cleanPhone);
  }

  Future<bool> _launchSms(String smsTo, String smsText) async {
    final targetPhone = AppConfig.normalizePhone(smsTo);
    final message = Uri.encodeComponent(smsText);
    final smsUris = [
      Uri.parse('smsto:$targetPhone?body=$message'),
      Uri.parse('sms:$targetPhone?body=$message'),
    ];

    for (final smsUri in smsUris) {
      try {
        if (!await canLaunchUrl(smsUri)) {
          continue;
        }

        final launched = await launchUrl(
          smsUri,
          mode: LaunchMode.externalApplication,
        );
        if (launched) {
          return true;
        }
      } catch (_) {
        continue;
      }
    }

    return false;
  }

  Future<void> _checkRegistrationStatus(String phone) async {
    if (_isCheckingStatus) return;

    _isCheckingStatus = true;
    try {
      final response = await _apiService.checkPhonesAuthStatus(phone);
      if (!mounted) return;

      if (response != null && response['status'] == 'approved') {
        _pendingSmsPhone = null;
        _timer?.cancel();
        _saveUserPhoneAndGoHome(response['user_phone'] ?? phone);
      } else if (response != null && response['status'] == 'expired') {
        _pendingSmsPhone = null;
        _timer?.cancel();
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppConfig.tr("sms_didn't_send"))),
        );
      }
    } finally {
      _isCheckingStatus = false;
    }
  }

  void _startPolling(String phone) {
    _timer?.cancel();
    if (mounted) {
      setState(() => _isLoading = true);
    }

    _timer = Timer.periodic(const Duration(seconds: 3), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      unawaited(_checkRegistrationStatus(phone));
    });
  }

  void _saveUserPhoneAndGoHome(String phone) async {
    await _apiService.saveUserLogin(phone);

    if (mounted) {
      setState(() => _isLoading = false);
      context.go('/home');
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _pendingSmsPhone != null) {
      unawaited(_checkRegistrationStatus(_pendingSmsPhone!));
    }
  }

  String _smsInstructionText() {
    final targetPhone = _smsTo.isNotEmpty ? _smsTo : AppConfig.smsRegistrationPhone;
    if (AppConfig.currentLang == "ru") {
      return "Отправьте SMS на номер $targetPhone";
    }
    return "$targetPhone nomere SMS iberin";
  }

  String _smsBodyInstructionText() {
    final text = _smsText.isNotEmpty ? _smsText : AppConfig.smsRegistrationText;
    if (AppConfig.currentLang == "ru") {
      return "Текст SMS: $text";
    }
    return "SMS tekst: $text";
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    // Очищаем все контроллеры и фокус-ноды из памяти
    for (var controller in _controllers) {
      controller.dispose();
    }
    for (var node in _focusNodes) {
      node.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ValueListenableBuilder<String>(
      valueListenable: AppConfig.languageNotifier,
      builder: (context, lang, child) {
        return Scaffold(
          backgroundColor: theme.scaffoldBackgroundColor,
          appBar: AppBar(
            elevation: 0,
            backgroundColor: Colors.transparent,
            leading: IconButton(
              onPressed: () => context.go('/home'),
              icon: const Icon(Icons.arrow_back_ios, color: Colors.green),
            ),
          ),
          body: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20), // Немного расширил отступы, чтобы 8 плашек влезли красивее
              child: Column(
                children: [
                  const SizedBox(height: 20),
                  _buildLogo(),
                  const SizedBox(height: 24),
                  Text(
                    AppConfig.tr("login_welcome"),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: theme.textTheme.bodyMedium?.color?.withOpacity(0.6),
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 50),
                  _isLoading ? _buildLoadingState(theme) : _buildInputState(theme),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildLogo() {
    return Center(
      child: Container(
        width: 240,
        height: 240,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 15,
              spreadRadius: 2,
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Transform.scale(
          scale: 1.8,
          alignment: const Alignment(0.0, -0.2),
          child: Image.asset(
            'assets/images/d_logo.png',
            fit: BoxFit.contain,
          ),
        ),
      ),
    );
  }

  Widget _buildLoadingState(ThemeData theme) {
    return Column(
      children: [
        const CircularProgressIndicator(color: Colors.green),
        const SizedBox(height: 24),
        Text(
          _smsInstructionText(),
          style: const TextStyle(color: Colors.green, fontWeight: FontWeight.w500),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        Text(
          _smsBodyInstructionText(),
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 18,
            color: Colors.green,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          AppConfig.tr("after_sms_will_new_page"),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12,
            color: theme.textTheme.bodySmall?.color?.withOpacity(0.5),
          ),
        ),
        const SizedBox(height: 16),
        TextButton.icon(
          onPressed: () => unawaited(_launchSms(_smsTo, _smsText)),
          icon: const Icon(Icons.sms_outlined, color: Colors.green),
          label: Text(
            AppConfig.currentLang == "ru" ? "Открыть SMS" : "SMS ac",
            style: const TextStyle(color: Colors.green),
          ),
        ),
      ],
    );
  }

  Widget _buildInputState(ThemeData theme) {
    return Column(
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 12, left: 4),
            child: Text(
              AppConfig.tr("wait_to_approve_sms"),
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: theme.textTheme.bodyMedium?.color?.withOpacity(0.6),
              ),
            ),
          ),
        ),

        // Горизонтальный ряд: Код страны + 8 Квадратов ввода
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              "+993",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: theme.textTheme.bodyLarge?.color,
              ),
            ),
            ...List.generate(8, (index) {
              return SmsDigitInput(
                controller: _controllers[index],
                focusNode: _focusNodes[index],
                onChanged: (value) {
                  if (value.isNotEmpty) {
                    // Если цифра введена — прыгаем на следующий квадрат
                    if (index < 7) {
                      _focusNodes[index + 1].requestFocus();
                    } else {
                      // Если заполнили последний — скрываем клавиатуру
                      _focusNodes[index].unfocus();
                    }
                  } else {
                    // Если нажали Backspace (стерли символ) — возвращаемся назад
                    if (index > 0) {
                      _focusNodes[index - 1].requestFocus();
                    }
                  }
                },
              );
            }),
          ],
        ),
        const SizedBox(height: 30),
        SizedBox(
          width: double.infinity,
          height: 55,
          child: ElevatedButton(
            onPressed: () {
              final fullPhone = _getFullPhoneNumber();
              // Проверяем, что заполнены все 8 квадратов (+993 — это 4 символа + 8 цифр = 12)
              if (fullPhone.length == 12) {
                _sendVerificationSms(fullPhone);
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("Пожалуйста, заполните все 8 цифр номера телефона")),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
              elevation: 0,
            ),
            child: Text(
              AppConfig.tr("approve_by_sms"),
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
        Text(
          AppConfig.tr("accept_conditions"),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 11,
            color: theme.textTheme.bodySmall?.color?.withOpacity(0.5),
          ),
        ),
      ],
    );
  }
}

// Отдельный переиспользуемый виджет для одного квадрата цифры
class SmsDigitInput extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onChanged;

  const SmsDigitInput({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SizedBox(
      width: 35, // Оптимальный размер, чтобы 8 штук ровно уместились на экранах большинства телефонов
      height: 48,
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        keyboardType: TextInputType.number,
        textAlign: TextAlign.center,
        maxLength: 1,
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: theme.textTheme.bodyLarge?.color,
        ),
        decoration: InputDecoration(
          counterText: "", // Прячем счетчик символов "0/1" снизу
          contentPadding: EdgeInsets.zero,
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: theme.dividerColor),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: Colors.green, width: 2),
          ),
          fillColor: theme.cardTheme.color?.withOpacity(0.5),
          filled: true,
        ),
        onChanged: onChanged,
      ),
    );
  }
}
