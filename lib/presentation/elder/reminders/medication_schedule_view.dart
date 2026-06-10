import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:ungdung_antam/core/services/database_service.dart';
// import '../../services/notification_service.dart'; // Bỏ comment nếu bạn có hàm hủy báo thức

class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({super.key});

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  List<Map<String, dynamic>> _medicines = [];
  bool _isLoading = true;

  // --- Bảng màu chuẩn theo Design System của App ---
  static const Color kPrimary = Color(0xFF00385E);
  static const Color kSurface = Color(0xFFF7F9FB);
  static const Color kSurfaceContainerLowest = Color(0xFFFFFFFF);
  static const Color kSecondary = Color(0xFF54615A);
  static const Color kSecondaryContainer = Color(0xFFD8E6DC);
  static const Color kOnSecondaryContainer = Color(0xFF5A6760);

  @override
  void initState() {
    super.initState();
    _loadMedicines(); // Gọi dữ liệu ngay khi mở màn hình
  }

  // --- HÀM LẤY DỮ LIỆU TỪ SQLITE ---
  Future<void> _loadMedicines() async {
    setState(() => _isLoading = true);
    try {
      final data = await DBService.getMedicines();
      setState(() {
        _medicines = data;
      });
    } catch (e) {
      debugPrint("Lỗi tải dữ liệu thuốc: $e");
    } finally {
      setState(() => _isLoading = false);
    }
  }

  // --- HÀM XÓA DỮ LIỆU ---
  Future<void> _deleteMedicine(int id) async {
    await DBService.deleteMedicine(id);
    // await NotificationService.cancelNotification(id); // Hủy luôn chuông báo thức nếu có
    _loadMedicines(); // Tải lại danh sách

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Đã xóa lịch nhắc uống thuốc!")),
    );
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
      appBar: AppBar(
        backgroundColor: kSurface.withValues(alpha: 0.95),
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        title: const Text(
          "Lịch Uống Thuốc",
          style: TextStyle(
            fontFamily: 'Manrope',
            fontWeight: FontWeight.w900,
            color: kPrimary,
            fontSize: 24,
            letterSpacing: -0.5,
          ),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: kPrimary))
          : _medicines.isEmpty
          ? _buildEmptyState()
          : _buildMedicineList(),
    );
  }

  // --- GIAO DIỆN KHI CHƯA CÓ THUỐC NÀO TRONG DB ---
  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: kSecondaryContainer.withValues(alpha: 0.5),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.event_busy_rounded,
              size: 64,
              color: kSecondary,
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            "Chưa có lịch uống thuốc",
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: kPrimary,
            ),
          ),
          const SizedBox(height: 8),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 40),
            child: Text(
              "Hôm nay ông bà chưa có lịch uống thuốc nào. Hãy vào màn hình Quét Thuốc để thêm nhé!",
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: Colors.black54,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- GIAO DIỆN DANH SÁCH THUỐC ĐÃ LƯU ---
  Widget _buildMedicineList() {
    return RefreshIndicator(
      color: kPrimary,
      onRefresh: _loadMedicines, // Vuốt xuống để làm mới
      child: ListView.builder(
        padding: const EdgeInsets.only(
          top: 16,
          bottom: 100,
          left: 24,
          right: 24,
        ),
        itemCount: _medicines.length,
        itemBuilder: (context, index) {
          final med = _medicines[index];
          return _buildMedicineCard(med);
        },
      ),
    );
  }

  Widget _buildMedicineCard(Map<String, dynamic> med) {
    // med['time'] thường lưu dạng "08:00 AM" hoặc "20:00" tùy cấu hình của bạn
    final String timeStr = med['time'] ?? "--:--";
    final String name = med['name'] ?? "Thuốc chưa rõ";
    final String dose = med['dose'] ?? "1 viên";
    final String note = med['note'] ?? "";
    final bool isDaily = (med['isDaily'] == 1); // Trạng thái nhắc nhở hàng ngày
    final int id = med['id'];

    return Dismissible(
      key: Key(id.toString()),
      direction: DismissDirection.endToStart,
      background: Container(
        margin: const EdgeInsets.only(bottom: 20),
        decoration: BoxDecoration(
          color: Colors.red.shade100,
          borderRadius: BorderRadius.circular(24),
        ),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        child: const Icon(
          Icons.delete_outline_rounded,
          color: Colors.red,
          size: 32,
        ),
      ),
      onDismissed: (direction) => _deleteMedicine(id), // Gọi hàm xóa khi vuốt
      child: Container(
        margin: const EdgeInsets.only(bottom: 20),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: kSurfaceContainerLowest,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.grey.shade200),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Cột Giờ uống
            Container(
              width: 80,
              padding: const EdgeInsets.symmetric(vertical: 16),
              decoration: BoxDecoration(
                color: kPrimary.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                children: [
                  const Icon(
                    Icons.access_time_filled_rounded,
                    color: kPrimary,
                    size: 20,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    timeStr,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 18,
                      color: kPrimary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),

            // Cột Thông tin
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Label Liều lượng
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: kSecondaryContainer,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          dose,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: kOnSecondaryContainer,
                          ),
                        ),
                      ),
                      if (isDaily) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.blue.shade50,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            "Hàng ngày",
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: Colors.blue,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),

                  // Lưu ý từ AI (Nếu có)
                  if (note.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.info_outline_rounded,
                          size: 16,
                          color: Colors.orange,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            note,
                            style: TextStyle(
                              fontSize: 13,
                              fontStyle: FontStyle.italic,
                              color: Colors.grey.shade600,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
