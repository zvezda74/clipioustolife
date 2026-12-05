import 'package:clipious/comments/models/comment.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> commentJson({
  Object? authorThumbnails,
  String? authorThumbnail,
}) =>
    {
      'author': 'Author',
      if (authorThumbnails != null) 'authorThumbnails': authorThumbnails,
      if (authorThumbnail != null) 'authorThumbnail': authorThumbnail,
      'authorId': 'author-id',
      'authorUrl': '/channel/author-id',
      'isEdited': false,
      'content': 'Comment',
      'publishedText': '1 hour ago',
      'likeCount': 0,
      'commentId': 'comment-id',
      'authorIsChannelOwner': false,
    };

void main() {
  group('Comment.fromJson', () {
    test('uses the single author thumbnail when the list is null', () {
      final json = commentJson(
        authorThumbnail: 'https://yt3.ggpht.com/avatar',
      )..['authorThumbnails'] = null;
      final comment = Comment.fromJson(json);

      expect(comment.authorThumbnails, hasLength(1));
      expect(comment.authorThumbnails.single.url,
          'https://yt3.ggpht.com/avatar');
    });

    test('uses the single author thumbnail when the list is empty', () {
      final comment = Comment.fromJson(commentJson(
        authorThumbnails: [],
        authorThumbnail: 'https://yt3.ggpht.com/avatar',
      ));

      expect(comment.authorThumbnails, hasLength(1));
      expect(comment.authorThumbnails.single.url,
          'https://yt3.ggpht.com/avatar');
    });

    test('keeps list thumbnails when present', () {
      final comment = Comment.fromJson(commentJson(
        authorThumbnails: [
          {
            'quality': 'default',
            'url': 'https://example.com/avatar',
            'width': 32,
            'height': 32
          }
        ],
        authorThumbnail: 'https://yt3.ggpht.com/fallback',
      ));

      expect(comment.authorThumbnails, hasLength(1));
      expect(comment.authorThumbnails.single.url, 'https://example.com/avatar');
    });

    test('uses an empty list when neither thumbnail field is provided', () {
      final comment = Comment.fromJson(commentJson());

      expect(comment.authorThumbnails, isEmpty);
    });
  });
}
