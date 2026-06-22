import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:ungdung_antam/core/services/firebase_data_service.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key, this.embeddedInTab = false});

  final bool embeddedInTab;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  // --- Theme Colors (Đồng bộ M3) ---
  static const Color kPrimary = Color(0xFF005050);
  static const Color kSurface = Color(0xFFF7F9FF);
  static const Color kSurfaceContainerLowest = Color(0xFFFFFFFF);
  static const Color kOnSurface = Color(0xFF181C20);
  static const Color kOnSurfaceVariant = Color(0xFF3E4948);

  DateTime _selectedDate = DateTime.now();
  String? _elderDeviceId;

  @override
  void initState() {
    super.initState();
    _loadLinkedElder();
  }

  Future<void> _loadLinkedElder() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      final data = doc.data();
      if (data != null &&
          data['linked_elders'] != null &&
          (data['linked_elders'] as List).isNotEmpty) {
        setState(() {
          _elderDeviceId = data['linked_elders'][0];
        });
      }
    }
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
        backgroundColor: const Color(0xffF0F4F4).withValues(alpha: 0.9),
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text(
          "Lịch sử uống thuốc",
          style: TextStyle(
            color: kOnSurface,
            fontFamily: 'Manrope',
            fontWeight: FontWeight.w600,
            fontSize: 18,
          ),
        ),
        iconTheme: const IconThemeData(color: kPrimary),
        automaticallyImplyLeading: !widget.embeddedInTab,
        leading: widget.embeddedInTab
            ? null
            : IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => Navigator.maybePop(context),
              ),
        actions: [
          IconButton(
            icon: const Icon(Icons.calendar_month_outlined),
            onPressed: _pickDate,
          ),
        ],
      ),
      body: _elderDeviceId == null
          ? const Center(child: Text("Chưa kết nối với thiết bị cha mẹ."))
          : Column(
              children: [
                // 1. Header Tóm tắt Hôm nay
                _buildSummaryHeader(),

                // 2. Danh sách Timeline Lịch sử từ Firestore
                Expanded(
                  child: StreamBuilder<QuerySnapshot>(
                    stream: FirebaseProvider().getMedicationHistory(
                      _elderDeviceId!,
                    ),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                        return const Center(
                          child: Text("Không có lịch sử uống thuốc."),
                        );
                      }

                      // Lọc theo ngày đã chọn
                      final docs = snapshot.data!.docs.where((doc) {
                        final timestamp = (doc['timestamp'] as Timestamp?)
                            ?.toDate();
                        if (timestamp == null) return false;
                        return timestamp.day == _selectedDate.day &&
                            timestamp.month == _selectedDate.month &&
                            timestamp.year == _selectedDate.year;
                      }).toList();

                      if (docs.isEmpty) {
                        return const Center(
                          child: Text("Không có dữ liệu cho ngày này."),
                        );
                      }

                      return ListView.builder(
                        padding: const EdgeInsets.all(20),
                        itemCount: docs.length,
                        itemBuilder: (context, index) {
                          final item =
                              docs[index].data() as Map<String, dynamic>;
                          final timestamp = (item['timestamp'] as Timestamp?)
                              ?.toDate();
                          final timeStr = timestamp != null
                              ? DateFormat('HH:mm').format(timestamp)
                              : "--:--";

                          return _buildHistoryCard({
                            "time": timeStr,
                            "medicine": item['pill_name'] ?? "Không rõ",
                            "status": item['status'] ?? "missed",
                            "note": item['note'] ?? "",
                          });
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }

  // --- WIDGETS ---

  // Phần tóm tắt tổng quan
  Widget _buildSummaryHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Color(0x26BEC9C8))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _formatSelectedDate(_selectedDate),
            style: TextStyle(
              fontFamily: 'Manrope',
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: kPrimary,
            ),
          ),
          const SizedBox(height: 8),
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseProvider().getMedicationHistory(_elderDeviceId!),
            builder: (context, snapshot) {
              int taken = 0;
              int missed = 0;
              if (snapshot.hasData) {
                final docs = snapshot.data!.docs.where((doc) {
                  final timestamp = (doc['timestamp'] as Timestamp?)?.toDate();
                  if (timestamp == null) return false;
                  return timestamp.day == _selectedDate.day &&
                      timestamp.month == _selectedDate.month &&
                      timestamp.year == _selectedDate.year;
                });
                for (var doc in docs) {
                  if (doc['status'] == 'taken') {
                    taken++;
                  } else {
                    missed++;
                  }
                }
              }
              return Row(
                children: [
                  _buildStatChip("Đã uống: $taken", Colors.green),
                  const SizedBox(width: 12),
                  _buildStatChip("Bỏ lỡ: $missed", Colors.redAccent),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildStatChip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'Inter',
          color: color,
          fontWeight: FontWeight.w600,
          fontSize: 13,
        ),
      ),
    );
  }

  // Thẻ chi tiết từng cữ thuốc (Bento Card Style)
  Widget _buildHistoryCard(Map<String, dynamic> item) {
    bool isTaken = item['status'] == 'taken';
    bool isMissed = item['status'] == 'missed';

    Color statusColor = isTaken
        ? Colors.green
        : (isMissed ? Colors.redAccent : Colors.grey.shade500);

    IconData statusIcon = isTaken
        ? Icons.check_circle_rounded
        : (isMissed ? Icons.cancel_rounded : Icons.schedule_rounded);

    String statusText = isTaken
        ? "Đã uống"
        : (isMissed ? "Chưa uống" : "Sắp tới");

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: kSurfaceContainerLowest,
        borderRadius: BorderRadius.circular(24), // Bo góc xxl
        border: Border.all(color: const Color(0x26BEC9C8)),
        boxShadow: const [
          BoxShadow(
            blurRadius: 20,
            color: Color(0x08000000), // Bóng mờ nhẹ
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Cột Thời gian
          Column(
            children: [
              Text(
                item['time'],
                style: const TextStyle(
                  fontFamily: 'Manrope',
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: kOnSurface,
                ),
              ),
              const SizedBox(height: 8),
              Icon(statusIcon, color: statusColor, size: 28),
            ],
          ),
          const SizedBox(width: 20),
          // Cột Nội dung
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item['medicine'],
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: kOnSurface,
                  ),
                ),
                const SizedBox(height: 6),
                // Nhãn Trạng thái (Đã uống / Chưa uống / Sắp tới)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    statusText,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: statusColor,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                // Ghi chú (Ví dụ: Báo cáo từ AI)
                if (item['note'] != null && item['note'].isNotEmpty)
                  Text(
                    "Ghi chú: ${item['note']}",
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 13,
                      color: kOnSurfaceVariant.withValues(alpha: 0.8),
                      fontStyle: FontStyle.italic,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickDate() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (pickedDate == null) return;

    setState(() {
      _selectedDate = pickedDate;
    });
  }

  String _formatSelectedDate(DateTime date) {
    final now = DateTime.now();
    final isToday =
        date.year == now.year && date.month == now.month && date.day == now.day;

    if (isToday) {
      return 'Hôm nay, ${date.day} tháng ${date.month}';
    }

    return '${date.day} tháng ${date.month}, ${date.year}';
  }
}
