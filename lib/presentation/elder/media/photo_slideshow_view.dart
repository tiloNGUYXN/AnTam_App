import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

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

  void _loadDeviceId() {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      setState(() {
        _elderDeviceId = 'AT-${user.uid.substring(0, 6).toUpperCase()}';
      });
    }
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
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final photos = snapshot.data!.docs;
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
                        return Image.network(data['url'], fit: BoxFit.contain);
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
                          child: const Text(
                            "Kỷ niệm gia đình",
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
