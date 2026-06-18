class HealthAdvice {
  const HealthAdvice({
    required this.id,
    required this.category,
    required this.title,
    required this.message,
    required this.sourceUrl,
  });

  final String id;
  final String category;
  final String title;
  final String message;
  final String sourceUrl;

  static const List<HealthAdvice> fallbackList = [
    HealthAdvice(
      id: 'fallback_nutrition',
      category: 'Dinh dưỡng',
      title: 'Eat Healthy',
      message:
          'Ưu tiên rau xanh, trái cây, ngũ cốc nguyên hạt và giảm muối để hỗ trợ huyết áp, tim mạch.',
      sourceUrl: 'https://odphp.health.gov/myhealthfinder',
    ),
    HealthAdvice(
      id: 'fallback_activity',
      category: 'Vận động',
      title: 'Get Active',
      message:
          'Duy trì đi bộ hoặc vận động nhẹ mỗi ngày, bắt đầu chậm và nghỉ khi thấy mệt.',
      sourceUrl: 'https://odphp.health.gov/myhealthfinder',
    ),
    HealthAdvice(
      id: 'fallback_prevention',
      category: 'Phòng ngừa',
      title: 'Preventive Care',
      message:
          'Khám sức khỏe định kỳ, đo huyết áp và hỏi bác sĩ về các xét nghiệm sàng lọc phù hợp.',
      sourceUrl: 'https://odphp.health.gov/myhealthfinder',
    ),
  ];
}
