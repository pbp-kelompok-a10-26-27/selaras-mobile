import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:selaras_mobile/core/theme/app_theme.dart';
import 'package:selaras_mobile/core/widgets/user_avatar.dart';
import 'package:selaras_mobile/features/feed/models/feed_post.dart';
import 'package:selaras_mobile/features/feed/widgets/feed_comment_tile.dart';
import 'package:selaras_mobile/features/helpdesk/models/ticket.dart';
import 'package:selaras_mobile/features/helpdesk/widgets/message_bubble.dart';

Future<void> _pump(WidgetTester tester, Widget child) => tester.pumpWidget(
  MaterialApp(
    theme: AppTheme.lightTheme,
    home: Scaffold(body: SingleChildScrollView(child: child)),
  ),
);

Map<String, dynamic> _author(String name, {String? username, String? avatar}) =>
    {
      'id': 'u-$name',
      'name': name,
      'username': ?username,
      'avatar_url': ?avatar,
    };

Map<String, dynamic> _comment(
  String text, {
  required Map<String, dynamic> author,
  List<Map<String, dynamic>> replies = const [],
}) => {
  'id': 'c-$text',
  'content': text,
  'author': author,
  'created_at': '2026-12-01T10:30:00+07:00',
  'replies': replies,
};

Map<String, dynamic> _message({
  required Map<String, dynamic> author,
  bool own = false,
  String text = 'Halo, ada kendala.',
}) => {
  'id': 1,
  'author': author,
  'is_admin_response': false,
  'is_own': own,
  'message': text,
  'reply_to': null,
  'created_at': '2026-12-01T10:30:00+07:00',
};

void main() {
  group('UserAvatar', () {
    testWidgets('shows the initials when there is no picture', (tester) async {
      await _pump(tester, const UserAvatar(name: 'Budi Santoso'));
      expect(find.text('BS'), findsOneWidget);
      expect(find.byType(Image), findsNothing);
    });

    testWidgets('uses one letter for one name, and a mark for none', (
      tester,
    ) async {
      await _pump(
        tester,
        const Column(
          children: [
            UserAvatar(name: 'sari'),
            UserAvatar(name: ''),
          ],
        ),
      );
      expect(find.text('S'), findsOneWidget);
      expect(find.text('?'), findsOneWidget);
    });

    testWidgets('shows the picture when there is one', (tester) async {
      await _pump(
        tester,
        const UserAvatar(name: 'Budi', imageUrl: 'https://example.com/b.png'),
      );
      expect(find.byType(Image), findsOneWidget);
    });

    testWidgets('falls back to initials if the picture will not load', (
      tester,
    ) async {
      await _pump(
        tester,
        const UserAvatar(name: 'Budi', imageUrl: 'https://example.com/b.png'),
      );
      await tester.pumpAndSettle();
      expect(find.text('B'), findsOneWidget);
    });

    testWidgets('is a circle of the size asked for', (tester) async {
      await _pump(tester, const UserAvatar(name: 'Budi', size: 44));
      expect(tester.getSize(find.byType(UserAvatar)), const Size(44, 44));
    });
  });

  group('feed comments', () {
    testWidgets('read their name, @username and what they said', (
      tester,
    ) async {
      final comment = FeedComment.fromJson(
        _comment(
          'Semangat ya!',
          author: _author('Budi Santoso', username: 'budi'),
        ),
      );
      await _pump(tester, FeedCommentTile(comment: comment));

      expect(find.text('Budi Santoso'), findsOneWidget);
      expect(find.text('@budi'), findsOneWidget);
      expect(find.text('Semangat ya!'), findsOneWidget);
      expect(find.byType(UserAvatar), findsOneWidget);
      expect(find.text('BS'), findsOneWidget);
    });

    testWidgets('replies look the same, under the comment', (tester) async {
      final comment = FeedComment.fromJson(
        _comment(
          'Semangat ya!',
          author: _author(
            'Budi Santoso',
            username: 'budi',
            avatar: 'https://example.com/budi.png',
          ),
          replies: [
            _comment(
              'Setuju banget',
              author: _author('Sari', username: 'sari', avatar: ''),
            ),
            _comment('Aku ikutan', author: _author('Rani', username: 'rani')),
          ],
        ),
      );
      await _pump(tester, FeedCommentTile(comment: comment));

      expect(find.byType(UserAvatar), findsNWidgets(3));
      for (final text in ['@budi', '@sari', '@rani', 'Setuju banget']) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      // The comment's picture exists; a reply with none shows initials
      expect(find.byType(Image), findsOneWidget);
      expect(find.text('S'), findsOneWidget);

      // Replies come below the comment, in order
      double top(String text) => tester.getTopLeft(find.text(text)).dy;
      expect(top('Semangat ya!'), lessThan(top('Setuju banget')));
      expect(top('Setuju banget'), lessThan(top('Aku ikutan')));
    });

    testWidgets('still read well from a server that sends no username', (
      tester,
    ) async {
      final comment = FeedComment.fromJson(
        _comment('Halo', author: _author('Budi')),
      );
      expect(comment.authorUsername, '');
      expect(comment.authorAvatarUrl, '');
      await _pump(tester, FeedCommentTile(comment: comment));

      expect(find.text('Budi'), findsOneWidget);
      expect(find.textContaining('@'), findsNothing);
    });

    testWidgets('fit a narrow phone with large text', (tester) async {
      tester.view.physicalSize = const Size(280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final comment = FeedComment.fromJson(
        _comment(
          'Semangat ya!',
          author: _author(
            'Budi Santoso Wijayakusuma',
            username: 'budi_santoso',
          ),
          replies: [
            _comment(
              'Setuju banget',
              author: _author('Sari Indah Permatasari', username: 'sari'),
            ),
          ],
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(2)),
            child: Scaffold(
              body: SingleChildScrollView(
                child: FeedCommentTile(comment: comment),
              ),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
    });

    test('keeps the username and picture of posts too', () {
      final post = FeedPost.fromJson({
        'id': 'p1',
        'content': 'Hari ke-5',
        'author': _author('Ayu', username: 'ayu', avatar: 'https://x/a.png'),
        'like_count': 1,
        'comment_count': 2,
        'liked_by_me': false,
        'is_owner': false,
        'created_at': '2026-12-01T10:30:00+07:00',
      });
      expect(post.authorUsername, 'ayu');
      expect(post.authorAvatarUrl, 'https://x/a.png');
    });
  });

  group('help desk messages', () {
    testWidgets('show the sender like a comment: picture, name, @username', (
      tester,
    ) async {
      final message = TicketMessage.fromJson(
        _message(
          author: {
            'name': 'Rani Admin',
            'username': 'rani',
            'avatar_url': '',
            'role': 'Admin',
          },
        ),
      );
      await _pump(tester, MessageBubble(message: message));

      expect(find.text('Rani Admin'), findsOneWidget);
      expect(find.text('@rani'), findsOneWidget);
      expect(find.text('Halo, ada kendala.'), findsOneWidget);
      expect(find.byType(UserAvatar), findsOneWidget);
      expect(find.text('RA'), findsOneWidget);
    });

    testWidgets('show your own messages with your picture as well', (
      tester,
    ) async {
      final message = TicketMessage.fromJson(
        _message(
          own: true,
          author: {
            'name': 'Steven',
            'username': 'steven',
            'avatar_url': 'https://example.com/s.png',
            'role': 'Pengguna',
          },
        ),
      );
      await _pump(tester, MessageBubble(message: message));

      expect(find.byType(UserAvatar), findsOneWidget);
      expect(find.byType(Image), findsOneWidget);
      expect(find.text('@steven'), findsOneWidget);
      // On the right, like a chat
      expect(
        tester.getCenter(find.byType(UserAvatar)).dx,
        greaterThan(
          tester.view.physicalSize.width / tester.view.devicePixelRatio / 2,
        ),
      );
    });

    test('keep working when the server sends only a name', () {
      final message = TicketMessage.fromJson(
        _message(author: {'name': 'Rani', 'role': 'Admin'}),
      );
      expect(message.authorUsername, '');
      expect(message.authorAvatarUrl, '');
    });
  });
}
