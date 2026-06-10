import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class CustomFrequencyScreen extends StatefulWidget {
  const CustomFrequencyScreen({super.key});

  @override
  State<CustomFrequencyScreen> createState() => _CustomFrequencyScreenState();
}

class _CustomFrequencyScreenState extends State<CustomFrequencyScreen> {
  // --- States ---
  String _selectedRoutine = 'Mỗi 2 ngày'; // Mặc định chọn mẫu đầu tiên

  // Trạng thái chọn ngày trong tuần (T2 -> CN). Mặc định T2, T4, T6 đang bật
  final List<bool> _selectedDays = [
    true,
    false,
    true,
    false,
    true,
    false,
    false,
  ];
  final List<String> _dayLabels = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];

  // --- Theme Colors ---
  static const Color kPrimary = Color(0xFF00385E);
  static const Color kPrimaryContainer = Color(0xFF025082);
  static const Color kPrimaryFixed = Color(0xFFCFE4FF);

  static const Color kSecondaryFixed = Color(0xFFD8E6DC);
  static const Color kOnSecondaryFixed = Color(0xFF121E18);

  static const Color kTertiary = Color(0xFF671B00);
  static const Color kTertiaryFixed = Color(0xFFFFDBD0);

  static const Color kSurface = Color(0xFFF7F9FB);
  static const Color kSurfaceContainerLowest = Color(0xFFFFFFFF);
  static const Color kSurfaceContainerLow = Color(0xFFF2F4F6);
  static const Color kOnSurfaceVariant = Color(0xFF41474F);
  static const Color kOutlineVariant = Color(0xFFC1C7D0);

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
      // 1. TOP APP BAR
      appBar: AppBar(
        backgroundColor: kSurface.withValues(alpha: 0.95),
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: kPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          "Tần suất tùy chỉnh",
          style: TextStyle(
            fontFamily: 'Manrope',
            fontWeight: FontWeight.w800,
            color: kPrimary,
            fontSize: 22,
            letterSpacing: -0.5,
          ),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            width: 40,
            height: 40,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: kSurfaceContainerLow,
              image: DecorationImage(
                image: NetworkImage(
                  'https://lh3.googleusercontent.com/aida-public/AB6AXuCyvroAOBggTrwxf53M6LfkFE_6wBD4UbNEuND3hkz7TDRhUTxCOLdk9jCo25lqHhp2D9y9mrqHrqX56OgY7EpN4o7z_YoPoeg1uZianUTHyIsh_oNsuCW5Tg7v23lzj5qToXw4Q6kKAxXQ3lQJbPiuPpOSrRUCGAnc7moxRaLlJn4mAbWcovEPf0qJN3_7PikdY6AdWEm59PslgEkHwwNutiQGgJzL2b6RQFOFOoPMzpcdukSu9X_jAWZerDrAYuA9Kbdg9waTma8',
                ),
                fit: BoxFit.cover,
              ),
            ),
          ),
        ],
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 2. QUICK SELECTION BENTO
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              child: Text(
                "ĐỊNH KỲ PHỔ BIẾN",
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                  letterSpacing: 1.5,
                  color: kOnSurfaceVariant,
                ),
              ),
            ),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 16,
              crossAxisSpacing: 16,
              childAspectRatio: 1.3,
              children: [
                _buildRoutineCard(
                  "Mỗi 2 ngày",
                  "Dành cho vận động nhẹ",
                  Icons.repeat,
                  kPrimaryFixed,
                  kPrimary,
                ),
                _buildRoutineCard(
                  "Mỗi tuần",
                  "Kiểm tra sức khỏe",
                  Icons.calendar_today,
                  kSecondaryFixed,
                  kOnSecondaryFixed,
                ),
                _buildRoutineCard(
                  "Mỗi 3 ngày",
                  "Theo dõi định kỳ",
                  Icons.history,
                  const Color(0xFFE6E8EA),
                  kPrimary,
                ),
                _buildCustomRoutineCard(),
              ],
            ),
            const SizedBox(height: 32),

            // 3. WEEKDAY SELECTOR
            _buildWeekdaySelector(),
            const SizedBox(height: 24),

            // 4. INFO ALERT
            _buildInfoAlert(),
            const SizedBox(height: 40),

            // 5. ACTION BUTTON
            _buildApplyButton(),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  // --- WIDGET HELPERS ---

  Widget _buildRoutineCard(
    String title,
    String subtitle,
    IconData icon,
    Color iconBg,
    Color iconColor,
  ) {
    bool isSelected = _selectedRoutine == title;

    return GestureDetector(
      onTap: () => setState(() => _selectedRoutine = title),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected
              ? kPrimaryFixed.withValues(alpha: 0.3)
              : kSurfaceContainerLowest,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: isSelected ? kPrimary : Colors.transparent,
            width: isSelected ? 2 : 0,
          ),
          boxShadow: [
            if (!isSelected)
              const BoxShadow(
                color: Colors.black12,
                blurRadius: 4,
                offset: Offset(0, 2),
              ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(icon, color: iconColor, size: 20),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontFamily: 'Manrope',
                    fontWeight: FontWeight.bold,
                    color: isSelected ? kPrimary : const Color(0xFF191C1E),
                  ),
                ),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontFamily: 'Manrope',
                    fontSize: 11,
                    color: kOnSurfaceVariant,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCustomRoutineCard() {
    bool isSelected = _selectedRoutine == "Tùy chọn khác";

    return GestureDetector(
      onTap: () => setState(() => _selectedRoutine = "Tùy chọn khác"),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: kSurfaceContainerLowest,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: isSelected ? kPrimary : kOutlineVariant,
            style: isSelected ? BorderStyle.solid : BorderStyle.none,
            width: 2,
          ),
          // Tạo hiệu ứng viền đứt nét giả lập nếu không được chọn
          // (Flutter chuẩn không hỗ trợ dashed border dễ dàng nên ta dùng Solid mờ hoặc gói ngoài)
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFECEEF0),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(
                Icons.add_circle,
                color: Color(0xFF191C1E),
                size: 20,
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Tùy chọn khác",
                  style: TextStyle(
                    fontFamily: 'Manrope',
                    fontWeight: FontWeight.bold,
                    color: isSelected ? kPrimary : const Color(0xFF191C1E),
                  ),
                ),
                const Text(
                  "Thiết lập riêng",
                  style: TextStyle(
                    fontFamily: 'Manrope',
                    fontSize: 11,
                    color: kOnSurfaceVariant,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWeekdaySelector() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: kSurfaceContainerLow,
        borderRadius: BorderRadius.circular(32),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                "Chọn ngày cụ thể",
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                  color: kPrimary,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: kSecondaryFixed,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  "Lặp lại hàng tuần",
                  style: TextStyle(
                    fontFamily: 'Manrope',
                    fontWeight: FontWeight.bold,
                    fontSize: 11,
                    color: kOnSecondaryFixed,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(7, (index) {
              bool isSelected = _selectedDays[index];
              bool isSunday = index == 6; // Chủ nhật (CN)

              // Màu sắc theo logic:
              // - Chủ nhật: Dùng dải màu Tertiary (Cam/Đỏ mờ)
              // - Ngày thường: Primary (Xanh biển)
              Color activeBgColor = isSunday
                  ? kTertiaryFixed
                  : kPrimaryContainer;
              Color activeTextColor = isSunday
                  ? const Color(0xFF390B00)
                  : Colors.white;
              Color dotColor = isSunday && isSelected
                  ? kTertiary
                  : (isSelected ? kPrimary : Colors.transparent);

              return GestureDetector(
                onTap: () {
                  setState(() {
                    _selectedDays[index] = !_selectedDays[index];
                    _selectedRoutine =
                        "Tùy chọn khác"; // Tự động nhảy sang custom khi chạm vào ngày
                  });
                },
                child: Column(
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 44,
                      height: 48,
                      decoration: BoxDecoration(
                        color: isSelected
                            ? activeBgColor
                            : kSurfaceContainerLowest,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: isSelected
                            ? const [
                                BoxShadow(
                                  color: Colors.black12,
                                  blurRadius: 4,
                                  offset: Offset(0, 2),
                                ),
                              ]
                            : null,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        _dayLabels[index],
                        style: TextStyle(
                          fontFamily: 'Manrope',
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: isSelected
                              ? activeTextColor
                              : kOnSurfaceVariant,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: dotColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoAlert() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: kTertiaryFixed.withValues(alpha: 0.3),
        borderRadius: const BorderRadius.horizontal(
          right: Radius.circular(24),
          left: Radius.circular(8),
        ),
        border: const Border(left: BorderSide(color: kTertiary, width: 4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info, color: kTertiary),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Thông tin lưu ý",
                  style: TextStyle(
                    fontFamily: 'Manrope',
                    fontWeight: FontWeight.bold,
                    color: kTertiary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  "Tần suất này sẽ tự động cập nhật vào lịch trình thông minh của bạn. Hãy đảm bảo người thân đã được thông báo về các thay đổi này để có sự chuẩn bị tốt nhất.",
                  style: TextStyle(
                    fontFamily: 'Manrope',
                    fontSize: 13,
                    height: 1.5,
                    color: const Color(0xFF842500).withValues(alpha: 0.8),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildApplyButton() {
    return Container(
      width: double.infinity,
      height: 60,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(colors: [kPrimary, kPrimaryContainer]),
        boxShadow: [
          BoxShadow(
            color: kPrimary.withValues(alpha: 0.3),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
        ),
        onPressed: () {
          // Trả về dữ liệu tần suất đã chọn cho màn hình AddMedicineScreen
          Navigator.pop(context, {
            'routine': _selectedRoutine,
            'days': _selectedDays,
          });
        },
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              "Áp dụng tần suất",
              style: TextStyle(
                fontFamily: 'Manrope',
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            SizedBox(width: 12),
            Icon(Icons.check_circle, color: Colors.white),
          ],
        ),
      ),
    );
  }
}
