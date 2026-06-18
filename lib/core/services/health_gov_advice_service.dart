import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:ungdung_antam/data/models/health_advice.dart';

class HealthGovAdviceService {
  HealthGovAdviceService({http.Client? client})
    : _client = client ?? http.Client();

  final http.Client _client;
  final List<HealthAdvice> _cache = [];
  int _cursor = 0;

  static const String _host = 'odphp.health.gov';
  static final List<_AdviceQuery> _queries = [
    _AdviceQuery.keyword('nutrition', 'Dinh dưỡng'),
    _AdviceQuery.keyword('physical activity', 'Vận động'),
    _AdviceQuery.keyword('prevention', 'Phòng ngừa'),
    _AdviceQuery.preventive('female'),
    _AdviceQuery.preventive('male'),
  ];

  Future<HealthAdvice> nextAdvice({bool forceRefresh = false}) async {
    if (_cache.isEmpty || forceRefresh) {
      final fetched = await fetchAdvice();
      _cache
        ..clear()
        ..addAll(fetched.isEmpty ? HealthAdvice.fallbackList : fetched);
      _cursor = 0;
    }

    if (_cache.isEmpty) {
      return const HealthAdvice(
        id: 'default_health_gov_advice',
        category: 'Phòng ngừa',
        title: 'MyHealthfinder',
        message:
            'Duy trì khám sức khỏe định kỳ, ăn uống lành mạnh và vận động nhẹ phù hợp thể trạng.',
        sourceUrl: 'https://odphp.health.gov/myhealthfinder',
      );
    }

    final advice = _cache[_cursor % _cache.length];
    _cursor += 1;
    return advice;
  }

  Future<List<HealthAdvice>> fetchAdvice() async {
    final results = <HealthAdvice>[];

    for (final query in _queries) {
      try {
        final response = await _client
            .get(query.uri)
            .timeout(const Duration(seconds: 8));
        if (response.statusCode != 200) continue;

        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        final resources = _extractResources(decoded, query.category);
        for (final resource in resources) {
          final advice = _mapResource(resource, query.category);
          if (advice != null && !results.any((item) => item.id == advice.id)) {
            results.add(advice);
          }
        }
      } catch (_) {
        // Bo qua query loi de cac query con lai hoac fallback tiep tuc hoat dong.
      }
    }

    return results;
  }

  List<Map<String, dynamic>> _extractResources(
    Map<String, dynamic> decoded,
    String category,
  ) {
    final result = decoded['Result'];
    if (result is! Map<String, dynamic>) return const [];

    final resources = result['Resources'];
    if (resources is! Map<String, dynamic>) return const [];

    final topicResources = resources['Resource'];
    if (topicResources != null) return _asMapList(topicResources);

    final all = resources['All'];
    if (all is Map<String, dynamic>) {
      return _asMapList(all['Resource']);
    }

    return const [];
  }

  HealthAdvice? _mapResource(Map<String, dynamic> resource, String category) {
    final id = _readString(resource['Id']);
    final title = _readString(resource['Title']);
    final categories = _readString(resource['Categories']);
    if (id.isEmpty || title.isEmpty) return null;
    if (_isNotForOlderAdults('$title $categories')) return null;

    final content = _firstSectionContent(resource);
    final message = _buildVietnameseMessage(
      title: title,
      categories: categories,
      content: content,
      category: category,
    );

    return HealthAdvice(
      id: id,
      category: _categoryFor(title, categories, category),
      title: title,
      message: message,
      sourceUrl: _readString(resource['AccessibleVersion']).isNotEmpty
          ? _readString(resource['AccessibleVersion'])
          : 'https://odphp.health.gov/myhealthfinder',
    );
  }

  List<Map<String, dynamic>> _asMapList(dynamic value) {
    if (value is List) {
      return value.whereType<Map<String, dynamic>>().toList();
    }
    if (value is Map<String, dynamic>) {
      return [value];
    }
    return const [];
  }

  String _firstSectionContent(Map<String, dynamic> resource) {
    final sections = resource['Sections'];
    if (sections is! Map<String, dynamic>) return '';

    final rawSection = sections['section'];
    final sectionList = _asMapList(rawSection);
    if (sectionList.isEmpty) return '';

    final content = _readString(sectionList.first['Content']);
    return _stripHtml(content);
  }

  String _buildVietnameseMessage({
    required String title,
    required String categories,
    required String content,
    required String category,
  }) {
    final text = '$title $categories $content'.toLowerCase();

    if (text.contains('sodium') || text.contains('salt')) {
      return 'Giảm muối/natri trong bữa ăn để hỗ trợ kiểm soát huyết áp và bảo vệ tim mạch.';
    }
    if (text.contains('blood pressure')) {
      return 'Đo huyết áp định kỳ và trao đổi với bác sĩ nếu chỉ số cao hoặc thay đổi bất thường.';
    }
    if (text.contains('calcium') ||
        text.contains('vitamin d') ||
        text.contains('bone') ||
        text.contains('osteoporosis')) {
      return 'Bổ sung canxi, vitamin D và vận động phù hợp để giúp xương chắc khỏe, giảm nguy cơ té ngã.';
    }
    if (text.contains('active') ||
        text.contains('activity') ||
        text.contains('exercise') ||
        text.contains('walking')) {
      return 'Duy trì vận động nhẹ như đi bộ, giãn cơ hoặc bài tập thăng bằng để tăng sức bền và phòng té ngã.';
    }
    if (text.contains('diabetes') || text.contains('blood sugar')) {
      return 'Theo dõi đường huyết, ăn uống điều độ và hỏi bác sĩ về cách phòng ngừa đái tháo đường type 2.';
    }
    if (text.contains('heart')) {
      return 'Ăn uống lành mạnh, vận động đều và kiểm tra các chỉ số tim mạch để giữ trái tim khỏe hơn.';
    }
    if (text.contains('vaccine') ||
        text.contains('immunization') ||
        text.contains('flu') ||
        text.contains('covid')) {
      return 'Hỏi bác sĩ về các mũi tiêm phòng phù hợp để giảm nguy cơ bệnh nặng khi tuổi cao.';
    }
    if (text.contains('screening') ||
        text.contains('test') ||
        text.contains('doctor') ||
        text.contains('checkup') ||
        text.contains('wellness')) {
      return 'Duy trì khám sức khỏe định kỳ và thực hiện các xét nghiệm sàng lọc theo khuyến nghị của bác sĩ.';
    }
    if (text.contains('eat') ||
        text.contains('food') ||
        text.contains('nutrition') ||
        text.contains('vegetable') ||
        text.contains('fruit')) {
      return 'Chọn thực phẩm tươi, nhiều rau quả, ngũ cốc nguyên hạt và hạn chế đường, muối, chất béo bão hòa.';
    }

    return switch (category) {
      'Dinh dưỡng' =>
        'Ăn đa dạng thực phẩm lành mạnh và uống đủ nước để hỗ trợ sức khỏe tổng thể mỗi ngày.',
      'Vận động' =>
        'Vận động nhẹ đều đặn, phù hợp thể trạng giúp duy trì cơ bắp, thăng bằng và tinh thần tốt hơn.',
      _ =>
        'Theo dõi sức khỏe định kỳ và trao đổi với bác sĩ về các biện pháp phòng bệnh phù hợp.',
    };
  }

  String _categoryFor(String title, String categories, String fallback) {
    final text = '$title $categories'.toLowerCase();
    if (text.contains('nutrition') ||
        text.contains('food') ||
        text.contains('eat') ||
        text.contains('sodium') ||
        text.contains('calcium')) {
      return 'Dinh dưỡng';
    }
    if (text.contains('activity') ||
        text.contains('active') ||
        text.contains('exercise')) {
      return 'Vận động';
    }
    return fallback;
  }

  bool _isNotForOlderAdults(String text) {
    final lower = text.toLowerCase();
    const blocked = [
      'pregnancy',
      'pregnant',
      'child',
      'children',
      'parent',
      'baby',
      'teen',
      'adolescent',
      'youth',
    ];
    return blocked.any(lower.contains);
  }

  String _stripHtml(String html) {
    return html
        .replaceAll(RegExp(r'<[^>]*>'), ' ')
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&amp;', '&')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&rsquo;', "'")
        .replaceAll('&ldquo;', '"')
        .replaceAll('&rdquo;', '"')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  String _readString(dynamic value) => value?.toString().trim() ?? '';
}

class _AdviceQuery {
  _AdviceQuery._({required this.uri, required this.category});

  _AdviceQuery.keyword(String keyword, String category)
    : this._(
        uri: Uri(
          scheme: 'https',
          host: HealthGovAdviceService._host,
          path: '/myhealthfinder/api/v4/topicsearch.json',
          queryParameters: {'keyword': keyword, 'lang': 'en'},
        ),
        category: category,
      );

  _AdviceQuery.preventive(String sex)
    : this._(
        uri: Uri(
          scheme: 'https',
          host: HealthGovAdviceService._host,
          path: '/myhealthfinder/api/v4/myhealthfinder.json',
          queryParameters: {
            'age': '70',
            'sex': sex,
            'tobaccoUse': 'no',
            'lang': 'en',
          },
        ),
        category: 'Phòng ngừa',
      );

  final Uri uri;
  final String category;
}
