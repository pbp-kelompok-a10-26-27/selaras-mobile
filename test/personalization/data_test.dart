import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:selaras_mobile/features/accounts/data/auth_api.dart';
import 'package:selaras_mobile/features/accounts/models/app_user.dart';
import 'package:selaras_mobile/features/personalization/data/personalization_api.dart';
import 'package:selaras_mobile/features/personalization/models/personalization.dart';

import '../support/fake_backend.dart';

Map<String, dynamic> optionsJson() => {
  'genders': [
    {'value': 'female', 'label': 'Perempuan'},
    {'value': 'male', 'label': 'Laki-laki'},
  ],
  'age_groups': [
    {'value': 'under_18', 'label': 'Di bawah 18'},
  ],
  'professions': [
    {'value': 'college', 'label': 'Mahasiswa'},
  ],
  'interests': [
    {'slug': 'daur-ulang', 'name': 'Daur Ulang'},
  ],
};

Map<String, dynamic> userJson([Map<String, dynamic> extra = const {}]) => {
  'id': 'u-1',
  'username': 'steven',
  'email': 'steven@example.com',
  ...extra,
};

void main() {
  group('AppUser', () {
    test('reads the personalisation fields', () {
      final user = AppUser.fromJson(
        userJson({
          'gender': 'female',
          'age_group': '18_24',
          'profession': 'college',
          'interests': ['daur-ulang', 'hemat-air'],
          'personalized': true,
        }),
      );

      expect(user.gender, 'female');
      expect(user.ageGroup, '18_24');
      expect(user.profession, 'college');
      expect(user.interests, ['daur-ulang', 'hemat-air']);
      expect(user.personalized, isTrue);
    });

    test('still reads a server that does not send them', () {
      final user = AppUser.fromJson(userJson());

      expect(user.gender, '');
      expect(user.interests, isEmpty);
      expect(user.personalized, isFalse);
    });

    test('keeps them when stored and read back', () {
      final user = AppUser.fromJson(
        userJson({
          'interests': ['berkebun'],
          'personalized': true,
        }),
      );

      final again = AppUser.fromJson(user.toJson());

      expect(again.interests, ['berkebun']);
      expect(again.personalized, isTrue);
    });
  });

  group('PersonalizationOptions', () {
    test('reads choices and interests', () {
      final options = PersonalizationOptions.fromJson(optionsJson());

      expect(options.genders.map((c) => c.value), ['female', 'male']);
      expect(options.genders.first.label, 'Perempuan');
      expect(options.professions.single.label, 'Mahasiswa');
      expect(options.interests.single.slug, 'daur-ulang');
      expect(options.interests.single.name, 'Daur Ulang');
    });

    test('shows interest names with each word capitalised', () {
      final options = PersonalizationOptions.fromJson({
        ...optionsJson(),
        'interests': [
          {'slug': 'makanan-berkelanjutan', 'name': 'makanan berkelanjutan'},
          {'slug': 'hemat-energi', 'name': 'Hemat energi'},
          {'slug': 'penghijauan', 'name': 'PENGHIJAUAN'},
        ],
      });

      expect(options.interests.map((i) => i.name), [
        'Makanan Berkelanjutan',
        'Hemat Energi',
        'Penghijauan',
      ]);
      // The slug is what is sent back, and stays as it is
      expect(options.interests.first.slug, 'makanan-berkelanjutan');
    });

    test('finds the label of a chosen value, or nothing', () {
      final options = PersonalizationOptions.fromJson(optionsJson());

      expect(options.labelOf(options.genders, 'male'), 'Laki-laki');
      expect(options.labelOf(options.genders, ''), isNull);
      expect(options.labelOf(options.genders, 'zzz'), isNull);
    });
  });

  group('PersonalizationAnswers', () {
    test('sends only what was answered', () {
      expect(const PersonalizationAnswers().toJson(), isEmpty);
      expect(
        const PersonalizationAnswers(
          gender: 'male',
          interests: {'berkebun'},
        ).toJson(),
        {
          'gender': 'male',
          'interests': ['berkebun'],
        },
      );
    });

    test('starts from what the account already has', () {
      final answers = PersonalizationAnswers.fromUser(
        AppUser.fromJson(
          userJson({
            'age_group': '25_34',
            'interests': ['hemat-air'],
          }),
        ),
      );

      expect(answers.ageGroup, '25_34');
      expect(answers.interests, {'hemat-air'});
      expect(answers.gender, '');
    });
  });

  group('PersonalizationApi', () {
    late List<http.Request> requests;
    late PersonalizationApi api;

    setUp(() {
      requests = [];
      api = PersonalizationApi(
        AuthApi(
          clientFactory: () => MockClient((request) async {
            requests.add(request);
            if (request.url.path.endsWith('/options/')) {
              return jsonResponse(optionsJson());
            }
            return jsonResponse(userJson({'personalized': true}));
          }),
        ),
      );
    });

    test('loads the options without a token', () async {
      final options = await api.options();

      expect(requests.single.method, 'GET');
      expect(
        requests.single.url.path,
        '/api/v1/accounts/personalization/options/',
      );
      expect(requests.single.headers.containsKey('Authorization'), isFalse);
      expect(options.interests, hasLength(1));
    });

    test('saves the answers and returns the updated user', () async {
      final user = await api.save(
        'token-1',
        const PersonalizationAnswers(
          gender: 'female',
          profession: 'college',
          interests: {'daur-ulang'},
        ),
      );

      final request = requests.single;
      expect(request.method, 'PATCH');
      expect(request.url.path, '/api/v1/accounts/me/personalization/');
      expect(request.headers['Authorization'], 'Token token-1');
      expect(jsonDecode(request.body), {
        'gender': 'female',
        'profession': 'college',
        'interests': ['daur-ulang'],
      });
      expect(user.personalized, isTrue);
    });
  });
}
