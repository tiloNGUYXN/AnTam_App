import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class ChatbotScreen extends StatefulWidget {
  const ChatbotScreen({super.key});

  @override
  State<ChatbotScreen> createState() => _ChatbotScreenState();
}

class _ChatbotScreenState extends State<ChatbotScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isTyping = false;

  // --- CẤU HÌNH GROQ API (MIỄN PHÍ 100% VÀ CỰC KỲ NHANH) ---
  final String _groqApiKey =
      '';
  final List<Map<String, String>> _chatHistory =
      []; // Lưu lịch sử cho AI hiểu ngữ cảnh
  final List<Map<String, dynamic>> _messages =
      []; // Lưu tin nhắn để vẽ lên màn hình

  // --- Bảng màu chuẩn ---
  static const Color kPrimary = Color(0xFF00385E);
  static const Color kPrimaryContainer = Color(0xFF025082);
  static const Color kPrimaryFixed = Color(0xFFCFE4FF);
  static const Color kSurface = Color(0xFFF7F9FB);
  static const Color kSurfaceContainerLowest = Color(0xFFFFFFFF);
  static const Color kSurfaceContainerLow = Color(0xFFF2F4F6);
  static const Color kSecondary = Color(0xFF54615A);
  static const Color kSecondaryContainer = Color(0xFFD8E6DC);
  static const Color kTertiary = Color(0xFF671B00);
  static const Color kTertiaryFixed = Color(0xFFFFDBD0);
  static const Color kOnSurface = Color(0xFF191C1E);
  static const Color kOnSurfaceVariant = Color(0xFF41474F);

  @override
  void initState() {
    super.initState();
    _initAI();
  }

  void _initAI() {
    // 1. Nhồi tính cách AI vào lịch sử chat (System Prompt)
    _chatHistory.add({
      "role": "system",
      "content":
          "Bạn là Trợ lý AI An Tâm, chuyên gia y tế cho người cao tuổi. Xưng 'cháu', gọi người dùng là 'bác'. Trả lời ngắn gọn, tiếng Việt chuẩn xác, ấm áp. Nếu người dùng kể triệu chứng nguy hiểm (đau ngực, khó thở, nhức đầu chóng mặt dữ dội...), bắt buộc trong câu trả lời phải có từ khóa 'Cấp cứu' hoặc 'SOS' và khuyên họ bấm nút. Tuyệt đối không kê đơn thuốc.",
    });

    // 2. Lời chào mở đầu hiển thị trên UI
    _messages.add({
      "isUser": false,
      "type": "basic",
      "text":
          "Chào bác, cháu là Trợ lý An Tâm. Hôm nay bác cảm thấy thế nào ạ? Cháu có thể giúp gì cho sức khỏe của bác hôm nay?",
      "time": "Hiện tại",
    });
  }

  void _sendMessage() async {
    if (_messageController.text.trim().isEmpty) return;

    final userText = _messageController.text.trim();

    setState(() {
      _messages.add({
        "isUser": true,
        "text": userText,
        "time": TimeOfDay.now().format(context),
      });
      _isTyping = true;
    });

    _messageController.clear();
    _scrollToBottom();

    // 3. Đưa tin nhắn user vào lịch sử API
    _chatHistory.add({"role": "user", "content": userText});

    try {
      // 4. Gọi GROQ API (Dùng model Llama 3 siêu nhanh của Meta)
      final response = await http.post(
        Uri.parse('https://api.groq.com/openai/v1/chat/completions'),
        headers: {
          'Content-Type': 'application/json; charset=utf-8',
          'Authorization': 'Bearer $_groqApiKey',
        },
        body: jsonEncode({
          "model": "llama-3.3-70b-versatile", // Model xịn nhất và miễn phí
          "messages": _chatHistory,
          "temperature": 0.5,
          "max_tokens": 1024,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        final aiText =
            data['choices'][0]['message']['content'] ?? "Lỗi phản hồi.";

        // 5. Lưu câu trả lời của AI vào lịch sử API
        _chatHistory.add({"role": "assistant", "content": aiText});

        if (!mounted) return;

        setState(() {
          _isTyping = false;

          // Logic kích hoạt thẻ Cảnh báo y tế UI
          String msgType =
              (aiText.toLowerCase().contains('sos') ||
                  aiText.toLowerCase().contains('cấp cứu'))
              ? 'warning'
              : 'basic';

          _messages.add({
            "isUser": false,
            "type": msgType,
            "text": aiText,
            "time": TimeOfDay.now().format(context),
          });
        });
        _scrollToBottom();
      } else {
        throw Exception("Mã lỗi ${response.statusCode}: ${response.body}");
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isTyping = false;
        _messages.add({
          "isUser": false,
          "type": "basic",
          "text":
              "Dạ cháu đang gặp lỗi kết nối. Bác chờ cháu chút nhé! Lỗi: $e",
          "time": TimeOfDay.now().format(context),
        });
        // Rút tin nhắn user ra khỏi lịch sử nếu lỗi mạng để tránh rác luồng chat
        _chatHistory.removeLast();
      });
      _scrollToBottom();
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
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
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
      ),
    );

    return Scaffold(
      backgroundColor: kSurface,
      appBar: _buildAppBar(),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 24,
                ),
                itemCount: _messages.length,
                itemBuilder: (context, index) {
                  final msg = _messages[index];
                  if (msg['isUser'] == true) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 24),
                      child: _buildUserMessage(
                        text: msg['text'],
                        time: msg['time'],
                      ),
                    );
                  } else {
                    if (msg['type'] == 'warning') {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 24),
                        child: _buildAIWarningMessage(
                          text: msg['text'],
                          time: msg['time'],
                        ),
                      );
                    } else {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 24),
                        child: _buildAIBasicMessage(
                          text: msg['text'],
                          time: msg['time'],
                        ),
                      );
                    }
                  }
                },
              ),
            ),
            if (_isTyping)
              Padding(
                padding: const EdgeInsets.only(left: 24, bottom: 12),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Row(
                    children: [
                      const Icon(
                        Icons.smart_toy_rounded,
                        color: Colors.grey,
                        size: 16,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        "Trợ lý đang phân tích...",
                        style: TextStyle(
                          fontFamily: 'Manrope',
                          color: Colors.grey.shade600,
                          fontStyle: FontStyle.italic,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            _buildFloatingInput(),
          ],
        ),
      ),
    );
  }

  // ==================== WIDGETS APPBAR ====================
  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: kSurface.withValues(alpha: 0.9),
      elevation: 0,
      scrolledUnderElevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios_new_rounded, color: kPrimary),
        onPressed: () => Navigator.pop(context),
      ),
      title: const Text(
        "An Tâm Support",
        style: TextStyle(
          fontFamily: 'Manrope',
          fontWeight: FontWeight.bold,
          fontSize: 22,
          color: kPrimary,
          letterSpacing: -0.5,
        ),
      ),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 16),
          child: Row(
            children: [
              const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    "TRỢ LÝ",
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: kSecondary,
                      letterSpacing: 1,
                    ),
                  ),
                  Text(
                    "Trợ lý AI",
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: kPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 12),
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: kSecondaryContainer,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: kPrimary.withValues(alpha: 0.1),
                    width: 2,
                  ),
                ),
                child: const Icon(
                  Icons.smart_toy_rounded,
                  color: kPrimary,
                  size: 24,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ==================== WIDGETS TIN NHẮN ====================
  Widget _buildAIBasicMessage({required String text, required String time}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            _buildAvatar(
              icon: Icons.smart_toy_rounded,
              bgColor: kSecondaryContainer,
              iconColor: kSecondary,
            ),
            const SizedBox(width: 12),
            Flexible(
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: kSurfaceContainerLowest,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(20),
                    topRight: Radius.circular(20),
                    bottomRight: Radius.circular(20),
                    bottomLeft: Radius.zero,
                  ),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Text(
                  text,
                  style: const TextStyle(
                    fontSize: 16,
                    height: 1.5,
                    color: kOnSurface,
                  ),
                ),
              ),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(left: 56, top: 4),
          child: Text(
            time,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: kOnSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildUserMessage({required String text, required String time}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Flexible(
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [kPrimary, kPrimaryContainer],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(20),
                    topRight: Radius.circular(20),
                    bottomLeft: Radius.circular(20),
                    bottomRight: Radius.zero,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black12,
                      blurRadius: 8,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: Text(
                  text,
                  style: const TextStyle(
                    fontSize: 16,
                    height: 1.5,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            _buildAvatar(
              icon: Icons.person_rounded,
              bgColor: kPrimaryFixed,
              iconColor: kPrimary,
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(right: 56, top: 4),
          child: Text(
            time,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: kOnSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAIWarningMessage({required String text, required String time}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: _buildAvatar(
                icon: Icons.smart_toy_rounded,
                bgColor: kSecondaryContainer,
                iconColor: kSecondary,
              ),
            ),
            const SizedBox(width: 12),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: kSurfaceContainerLowest,
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(20),
                        topRight: Radius.circular(20),
                        bottomRight: Radius.circular(20),
                        bottomLeft: Radius.zero,
                      ),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          text,
                          style: const TextStyle(
                            fontSize: 16,
                            height: 1.5,
                            color: kOnSurface,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: kSurfaceContainerLow,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Row(
                                children: [
                                  Icon(
                                    Icons.warning_rounded,
                                    color: kTertiary,
                                    size: 20,
                                  ),
                                  SizedBox(width: 8),
                                  Text(
                                    "Cảnh báo y tế",
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                      color: kTertiary,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                "Vui lòng bấm GỌI SOS ở màn hình chính hoặc liên hệ ngay cho người thân nếu thấy mệt mỏi.",
                                style: TextStyle(
                                  fontSize: 15,
                                  color: Colors.grey.shade800,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _buildActionChip("Gọi bác sĩ", kTertiaryFixed, kTertiary),
                      _buildActionChip(
                        "Kiểm tra huyết áp",
                        kSecondaryContainer,
                        kSecondary,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(left: 56, top: 8),
          child: Text(
            time,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: kOnSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActionChip(String label, Color bgColor, Color textColor) {
    return InkWell(
      onTap: () {},
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 13,
            color: textColor,
          ),
        ),
      ),
    );
  }

  Widget _buildAvatar({
    required IconData icon,
    required Color bgColor,
    required Color iconColor,
  }) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(color: bgColor, shape: BoxShape.circle),
      child: Icon(icon, color: iconColor, size: 20),
    );
  }

  // ==================== WIDGET INPUT DƯỚI CÙNG ====================
  Widget _buildFloatingInput() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Colors.grey.shade200)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 20,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.add_circle_outline_rounded, size: 28),
            color: kSecondary,
            onPressed: () {},
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: _messageController,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _sendMessage(),
              decoration: InputDecoration(
                hintText: "Hỏi về thuốc...",
                hintStyle: TextStyle(
                  color: Colors.grey.shade400,
                  fontWeight: FontWeight.w500,
                ),
                filled: true,
                fillColor: kSurfaceContainerLow,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 16,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none,
                ),
                suffixIcon: IconButton(
                  icon: const Icon(
                    Icons.mic_rounded,
                    color: kPrimary,
                    size: 24,
                  ),
                  onPressed: () {},
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          GestureDetector(
            onTap: _sendMessage,
            child: Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [kPrimary, kPrimaryContainer],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: kPrimary.withValues(alpha: 0.2),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Icon(Icons.send_rounded, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}
