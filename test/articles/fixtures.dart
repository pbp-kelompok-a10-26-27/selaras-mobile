import 'dart:convert';

const categoryJson = {'id': 1, 'name': 'Lingkungan', 'slug': 'lingkungan'};
const tagJson = {'id': 2, 'name': 'Daur ulang', 'slug': 'daur-ulang'};

Map<String, dynamic> articleJson({String title = 'Panduan hidup hijau'}) => {
  'id': 3,
  'title': title,
  'slug': 'panduan-hidup-hijau',
  'summary': 'Langkah sederhana untuk mengurangi sampah.',
  'category': categoryJson,
  'tags': [tagJson],
  'author_name': 'Rani',
  'image_url': null,
  'published_at': '2026-11-20T17:00:00+07:00',
  'read_by_me': true,
};

Map<String, dynamic> detailJson({
  String slug = 'panduan-hidup-hijau',
  String title = 'Panduan hidup hijau',
  bool read = false,
  List<Map<String, dynamic>> related = const [],
}) => {
  ...articleJson(title: title),
  'slug': slug,
  'read_by_me': read,
  'content': 'Mulai dengan memilah sampah organik.\n\nGunakan wadah yang ada di rumah.',
  'reading_minutes': 4,
  'reads_count': 11,
  'related_articles': related,
};

Map<String, dynamic> ownedJson({
  String slug = 'panduan-hidup-hijau',
  String title = 'Panduan hidup hijau',
  String status = 'DRAFT',
  String? note,
}) => {
  ...articleJson(title: title),
  'slug': slug,
  'status': status,
  'submitted_at': null,
  'updated_at': '2026-11-20T17:00:00+07:00',
  'review_note': ?note,
};

Map<String, dynamic> mineJson(
  List<Map<String, dynamic>> results, {
  int draft = 0,
  int pending = 0,
  int published = 0,
  int rejected = 0,
}) => {
  'results': results,
  'counts': {
    'DRAFT': draft,
    'PENDING': pending,
    'PUBLISHED': published,
    'REJECTED': rejected,
  },
};

final pngBytes = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR4nGMIXZX2HwAFIgJlA56oswAAAABJRU5ErkJggg==',
);
