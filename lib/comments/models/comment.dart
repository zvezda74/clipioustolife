import 'package:clipious/comments/models/comment_replies.dart';
import 'package:clipious/comments/models/creator_heart.dart';
import 'package:json_annotation/json_annotation.dart';

import '../../utils/models/image_object.dart';

part 'comment.g.dart';

@JsonSerializable(createFactory: false)
class Comment {
  String author;
  List<ImageObject> authorThumbnails = [];
  String authorId;
  String authorUrl;
  bool isEdited;
  String content;
  String publishedText;
  int likeCount;
  String commentId;
  bool authorIsChannelOwner = false;
  CreatorHeart? creatorHeart;
  CommentReplies? replies;

  Comment(
      this.author,
      this.authorThumbnails,
      this.authorId,
      this.authorUrl,
      this.isEdited,
      this.content,
      this.publishedText,
      this.likeCount,
      this.commentId,
      this.authorIsChannelOwner,
      this.creatorHeart,
      this.replies);

  factory Comment.fromJson(Map<String, dynamic> json) {
    final authorThumbnails = (json['authorThumbnails'] as List<dynamic>? ?? [])
        .map((e) => ImageObject.fromJson(e as Map<String, dynamic>))
        .toList();

    if (authorThumbnails.isEmpty) {
      final authorThumbnail = json['authorThumbnail'] as String?;
      if (authorThumbnail != null) {
        authorThumbnails.add(ImageObject(null, authorThumbnail, 0, 0));
      }
    }

    return Comment(
      json['author'] as String,
      authorThumbnails,
      json['authorId'] as String,
      json['authorUrl'] as String,
      json['isEdited'] as bool,
      json['content'] as String,
      json['publishedText'] as String,
      (json['likeCount'] as num).toInt(),
      json['commentId'] as String,
      json['authorIsChannelOwner'] as bool,
      json['creatorHeart'] == null
          ? null
          : CreatorHeart.fromJson(
              json['creatorHeart'] as Map<String, dynamic>),
      json['replies'] == null
          ? null
          : CommentReplies.fromJson(json['replies'] as Map<String, dynamic>),
    );
  }

  Map<String, dynamic> toJson() => _$CommentToJson(this);
}
