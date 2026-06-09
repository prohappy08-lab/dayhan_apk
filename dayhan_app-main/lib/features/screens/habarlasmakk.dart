import 'package:flutter/material.dart';
import 'package:second_project/features/views.dart';

class HabarlasmakScreen extends StatefulWidget {
  final String? chatPhone;
  final String? chatAdminPhone;

  const HabarlasmakScreen({super.key, this.chatPhone, this.chatAdminPhone});

  @override
  State<HabarlasmakScreen> createState() => _HabarlasmakScreenState();
}

class _HabarlasmakScreenState extends State<HabarlasmakScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final ApiService _apiService = ApiService();

  late Future<String> _userPhoneFuture;
  bool _isSending = false;

  final List<Map<String, dynamic>> _welcomeMessages = [
    {"text_key": "how_can_I_help_you", "isMe": false, "isWelcome": true},
    {"text_key": "when_my_product_will_approve", "isMe": true, "isWelcome": true},
  ];

  @override
  void initState() {
    super.initState();
    _userPhoneFuture = _apiService.getCurrentUserNumber();
  }

  String get _primaryAdminPhone {
    final admins = AppConfig.adminNumbers
        .map(AppConfig.normalizePhone)
        .where((phone) => phone.isNotEmpty)
        .toList();
    if (admins.isNotEmpty) return admins.first;
    return AppConfig.normalizePhone(AppConfig.registrationAdminPhone);
  }

  bool _isAdminChat(String currentPhone) {
    return widget.chatPhone?.isNotEmpty == true &&
        (AppConfig.isAdmin(currentPhone) || AppConfig.isOwner(currentPhone));
  }

  String _chatUserPhone(String currentPhone) {
    if (_isAdminChat(currentPhone)) {
      return AppConfig.normalizePhone(widget.chatPhone ?? "");
    }
    return AppConfig.normalizePhone(currentPhone);
  }

  String _chatAdminPhone(String currentPhone) {
    if (_isAdminChat(currentPhone)) {
      final conversationAdminPhone = AppConfig.normalizePhone(widget.chatAdminPhone ?? "");
      if (conversationAdminPhone.isNotEmpty) return conversationAdminPhone;
      return AppConfig.normalizePhone(currentPhone);
    }
    return _primaryAdminPhone;
  }

  String _titleFor(String currentPhone) {
    if (_isAdminChat(currentPhone)) {
      return _chatUserPhone(currentPhone);
    }
    return AppConfig.tr("admin");
  }

  Future<void> _sendMessage(String currentPhone) async {
    final text = _messageController.text.trim();
    if (text.isEmpty || _isSending) return;

    final userPhone = _chatUserPhone(currentPhone);
    final adminPhone = _chatAdminPhone(currentPhone);
    if (userPhone.isEmpty || adminPhone.isEmpty) return;

    setState(() => _isSending = true);
    final success = await _apiService.sendChatMessage(
      userPhone: userPhone,
      adminPhone: adminPhone,
      senderPhone: AppConfig.normalizePhone(currentPhone),
      text: text,
    );

    if (!mounted) return;

    if (success) {
      _messageController.clear();
      _scrollToBottom();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppConfig.tr("error_server"))),
      );
    }
    setState(() => _isSending = false);
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 150), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ValueListenableBuilder<String>(
      valueListenable: AppConfig.languageNotifier,
      builder: (context, lang, child) {
        return FutureBuilder<String>(
          future: _userPhoneFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator(color: Colors.green)),
              );
            }

            final currentPhone = AppConfig.normalizePhone(snapshot.data ?? "");
            final isLogin = currentPhone.isNotEmpty;
            final chatUserPhone = _chatUserPhone(currentPhone);
            final chatAdminPhone = _chatAdminPhone(currentPhone);

            return Scaffold(
              backgroundColor: theme.scaffoldBackgroundColor,
              drawer: Menu(userPhone: currentPhone),
              appBar: AppBar(
                backgroundColor: Colors.green,
                elevation: 0,
                centerTitle: true,
                title: Text(
                  _titleFor(currentPhone),
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                ),
                iconTheme: const IconThemeData(color: Colors.white),
              ),
              body: !isLogin
                  ? _buildAuthRequiredPlaceholder(theme)
                  : Column(
                      children: [
                        Expanded(
                          child: StreamBuilder<List<Map<String, dynamic>>>(
                            stream: _apiService.getChatMessagesStream(
                              userPhone: chatUserPhone,
                              adminPhone: chatAdminPhone,
                            ),
                            builder: (context, chatSnapshot) {
                              if (chatSnapshot.connectionState == ConnectionState.waiting &&
                                  !chatSnapshot.hasData) {
                                return const Center(child: CircularProgressIndicator(color: Colors.green));
                              }

                              final serverMessages = chatSnapshot.data ?? [];
                              final visibleMessages = serverMessages.isEmpty ? _welcomeMessages : serverMessages;

                              WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());

                              return ListView.builder(
                                controller: _scrollController,
                                padding: const EdgeInsets.all(15),
                                physics: const BouncingScrollPhysics(),
                                itemCount: visibleMessages.length,
                                itemBuilder: (context, index) {
                                  final msg = visibleMessages[index];
                                  final displayContent = msg.containsKey("text_key")
                                      ? AppConfig.tr(msg["text_key"].toString())
                                      : (msg["text"] ?? "").toString();
                                  final isMe = msg["isWelcome"] == true
                                      ? msg["isMe"] == true
                                      : AppConfig.normalizePhone((msg["sender_phone"] ?? "").toString()) == currentPhone;

                                  return _buildMessageBubble(displayContent, isMe, theme);
                                },
                              );
                            },
                          ),
                        ),
                        _buildMessageInput(theme, currentPhone),
                      ],
                    ),
            );
          },
        );
      },
    );
  }

  Widget _buildAuthRequiredPlaceholder(ThemeData theme) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(25.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.lock_person_rounded,
              size: 80,
              color: Colors.green.withOpacity(0.7),
            ),
            const SizedBox(height: 20),
            Text(
              AppConfig.tr("auth_required_title"),
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: theme.textTheme.bodyLarge?.color,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 10),
            Text(
              AppConfig.tr("auth_required_desc"),
              style: TextStyle(
                fontSize: 14,
                color: theme.textTheme.bodyMedium?.color?.withOpacity(0.6),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 25),
            ElevatedButton(
              onPressed: () {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (context) => const LoginScreen()),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
              child: Text(
                AppConfig.tr("login_btn"),
                style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessageBubble(String text, bool isMe, ThemeData theme) {
    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 6),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        decoration: BoxDecoration(
          color: isMe ? Colors.green : theme.cardTheme.color,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(isMe ? 16 : 0),
            bottomRight: Radius.circular(isMe ? 0 : 16),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Text(
          text,
          style: TextStyle(
            color: isMe ? Colors.white : theme.textTheme.bodyLarge?.color,
            fontSize: 15,
          ),
        ),
      ),
    );
  }

  Widget _buildMessageInput(ThemeData theme, String currentPhone) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 25),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 10,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _messageController,
              style: TextStyle(color: theme.textTheme.bodyLarge?.color),
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                hintText: AppConfig.tr("send_a_message"),
                hintStyle: TextStyle(
                  color: theme.textTheme.bodyMedium?.color?.withOpacity(0.4),
                  fontSize: 14,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(28),
                  borderSide: BorderSide.none,
                ),
                fillColor: theme.scaffoldBackgroundColor.withOpacity(0.8),
                filled: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              ),
              maxLines: 4,
              minLines: 1,
              onSubmitted: (_) => _sendMessage(currentPhone),
            ),
          ),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: _isSending ? null : () => _sendMessage(currentPhone),
            child: CircleAvatar(
              radius: 24,
              backgroundColor: _isSending ? Colors.grey : Colors.green,
              child: _isSending
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.send_rounded, color: Colors.white, size: 22),
            ),
          ),
        ],
      ),
    );
  }
}
