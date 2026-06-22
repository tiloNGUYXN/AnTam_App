import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

class PhotoSlideshowScreen extends StatefulWidget {
  const PhotoSlideshowScreen({super.key});

  @override
  State<PhotoSlideshowScreen> createState() => _PhotoSlideshowScreenState();
}

class _PhotoSlideshowScreenState extends State<PhotoSlideshowScreen> {
  final PageController _pageController = PageController();
  Timer? _timer;
  int _currentPage = 0;
  String? _elderDeviceId;

  @override
  void initState() {
    super.initState();
    _loadDeviceId();
  }

  Future<void> _loadDeviceId() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();
    final data = doc.data();
    if (data == null || !mounted) return;

    String? deviceId;
    if ((data['role'] ?? '').toString() == 'elder') {
      deviceId = _normalizeDeviceId((data['device_id'] ?? user.uid).toString());
      if ((data['device_id'] ?? '').toString().isEmpty) {
        await doc.reference.set({
          'device_id': deviceId,
        }, SetOptions(merge: true));
      }
    } else {
      final linked = data['linked_elders'] as List?;
      final linkedUids = data['linked_elder_uids'] as List?;
      if (linked != null && linked.isNotEmpty) {
        deviceId = _normalizeDeviceId(linked.first.toString());
      }
      if (deviceId == null && linkedUids != null && linkedUids.isNotEmpty) {
        deviceId = await _loadDeviceIdFromElderUid(linkedUids.first.toString());
      }
    }

    if (!mounted) return;
    setState(() => _elderDeviceId = deviceId);
  }

  void _startTimer(int totalPages) {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 5), (timer) {
      if (_currentPage < totalPages - 1) {
        _currentPage++;
      } else {
        _currentPage = 0;
      }
      if (_pageController.hasClients) {
        _pageController.animateToPage(
          _currentPage,
          duration: const Duration(milliseconds: 1000),
          curve: Curves.easeInOut,
        );
      }
    });
  }

  List<QueryDocumentSnapshot> _sortMemories(
    List<QueryDocumentSnapshot> photos,
  ) {
    final sorted = [...photos];
    sorted.sort((a, b) {
      final aData = a.data() as Map<String, dynamic>;
      final bData = b.data() as Map<String, dynamic>;
      final aDue = _isMemoryDue(aData);
      final bDue = _isMemoryDue(bData);
      if (aDue != bDue) return aDue ? -1 : 1;
      final aDate =
          _readDate(aData['date']) ??
          _readDate(aData['created_at']) ??
          _readDate(aData['created_at_client']) ??
          DateTime.fromMillisecondsSinceEpoch(0);
      final bDate =
          _readDate(bData['date']) ??
          _readDate(bData['created_at']) ??
          _readDate(bData['created_at_client']) ??
          DateTime.fromMillisecondsSinceEpoch(0);
      return bDate.compareTo(aDate);
    });
    return sorted;
  }

  String _normalizeDeviceId(String rawId) {
    final value = rawId.trim();
    if (value.startsWith('AT-')) return value;
    final seed = value.length >= 6 ? value.substring(0, 6) : value;
    return 'AT-${seed.toUpperCase()}';
  }

  Future<String?> _loadDeviceIdFromElderUid(String elderUid) async {
    final elderDoc = await FirebaseFirestore.instance
        .collection('users')
        .doc(elderUid)
        .get();
    final data = elderDoc.data();
    if (data == null) return null;
    return _normalizeDeviceId((data['device_id'] ?? elderUid).toString());
  }

  bool _isMemoryDue(Map<String, dynamic> data) {
    final reminder = _readDate(data['reminder_at']);
    final repeat = data['repeat_yearly'] as bool? ?? false;
    final now = DateTime.now();
    if (reminder == null) return false;
    if (repeat) {
      return reminder.month == now.month && reminder.day == now.day;
    }
    return !reminder.isAfter(DateTime(now.year, now.month, now.day, 23, 59));
  }

  DateTime? _readDate(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: _elderDeviceId == null
          ? const Center(child: CircularProgressIndicator())
          : StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('family_photos')
                  .where('device_id', isEqualTo: _elderDeviceId)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'Không tải được ảnh: ${snapshot.error}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white),
                      ),
                    ),
                  );
                }

                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final photos = _sortMemories(snapshot.data!.docs);
                if (photos.isEmpty) {
                  return const Center(
                    child: Text(
                      "Không có ảnh để trình chiếu",
                      style: TextStyle(color: Colors.white),
                    ),
                  );
                }

                // Khởi động trình chiếu khi có dữ liệu
                WidgetsBinding.instance.addPostFrameCallback(
                  (_) => _startTimer(photos.length),
                );

                return Stack(
                  children: [
                    PageView.builder(
                      controller: _pageController,
                      itemCount: photos.length,
                      onPageChanged: (idx) => _currentPage = idx,
                      itemBuilder: (context, index) {
                        final data =
                            photos[index].data() as Map<String, dynamic>;
                        final isDue = _isMemoryDue(data);
                        return Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.network(data['url'], fit: BoxFit.contain),
                            Positioned(
                              left: 24,
                              right: 24,
                              bottom: 110,
                              child: Container(
                                padding: const EdgeInsets.all(18),
                                decoration: BoxDecoration(
                                  color: Colors.black54,
                                  borderRadius: BorderRadius.circular(24),
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (isDue)
                                      Container(
                                        margin: const EdgeInsets.only(
                                          bottom: 8,
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 6,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF00A63E),
                                          borderRadius: BorderRadius.circular(
                                            99,
                                          ),
                                        ),
                                        child: const Text(
                                          'Kỷ niệm hôm nay',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    Text(
                                      (data['title'] ?? 'Kỷ niệm gia đình')
                                          .toString(),
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 24,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    if ((data['note'] ?? '')
                                        .toString()
                                        .isNotEmpty)
                                      Padding(
                                        padding: const EdgeInsets.only(top: 8),
                                        child: Text(
                                          data['note'].toString(),
                                          textAlign: TextAlign.center,
                                          style: const TextStyle(
                                            color: Colors.white70,
                                            fontSize: 16,
                                            height: 1.35,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                    Positioned(
                      top: 40,
                      left: 20,
                      child: IconButton(
                        icon: const Icon(
                          Icons.close,
                          color: Colors.white,
                          size: 40,
                        ),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ),
                    Positioned(
                      bottom: 40,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black54,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            DateFormat('dd/MM/yyyy').format(DateTime.now()),
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
    );
  }
}
