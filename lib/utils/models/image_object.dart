import 'package:json_annotation/json_annotation.dart';

part 'image_object.g.dart';

@JsonSerializable()
class ImageObject {
  String? quality;
  String url;
  int width;
  int height;

  ImageObject(this.quality, this.url, this.width, this.height);

  factory ImageObject.fromJson(Map<String, dynamic> json) =>
      _$ImageObjectFromJson(json);

  Map<String, dynamic> toJson() => _$ImageObjectToJson(this);

  static String proxyAuthorImageUrl(
    String imageUrl, {
    required bool useProxy,
    String? instanceUrl,
  }) {
    if (!useProxy || instanceUrl == null || instanceUrl.isEmpty) {
      return imageUrl;
    }

    final imageUri = Uri.tryParse(imageUrl);
    final instanceUri = Uri.tryParse(instanceUrl);
    const supportedHosts = {
      'yt3.googleusercontent.com',
      'yt3.ggpht.com',
      'lh3.googleusercontent.com',
    };

    if (imageUri == null ||
        !supportedHosts.contains(imageUri.host.toLowerCase()) ||
        instanceUri == null ||
        !instanceUri.hasScheme ||
        instanceUri.host.isEmpty) {
      return imageUrl;
    }

    final instancePath = instanceUri.path.replaceFirst(RegExp(r'/+$'), '');
    return Uri(
      scheme: instanceUri.scheme,
      userInfo: instanceUri.userInfo,
      host: instanceUri.host,
      port: instanceUri.hasPort ? instanceUri.port : null,
      path: '$instancePath/ggpht${imageUri.path}',
      query: imageUri.hasQuery ? imageUri.query : null,
      fragment: imageUri.hasFragment ? imageUri.fragment : null,
    ).toString();
  }

  static List<String> getThumbnailUrlsByPreferredOrder(
      List<ImageObject>? images) {
    return _getThumbnailsByPreferredORder(images).map((i) => i.url).toList();
  }

  static List<ImageObject> _getThumbnailsByPreferredORder(
      List<ImageObject>? images) {
    if (images != null && images.isNotEmpty) {
      List<ImageObject> imgs = List.from(images);
      imgs.sort((a, b) {
        final aHasDefault = a.quality?.contains("default") ?? false;
        final bHasDefault = b.quality?.contains("default") ?? false;

        if (bHasDefault == aHasDefault) {
          return (b.width * b.height).compareTo(a.width * a.height);
        } else {
          return (aHasDefault ? 0 : 1).compareTo(bHasDefault ? 0 : 1);
        }
      });
      return imgs;
    } else {
      return [];
    }
  }

  static ImageObject? getBestThumbnail(List<ImageObject>? images) {
    final imgs = _getThumbnailsByPreferredORder(images);
    if (imgs.isNotEmpty) {
      return imgs.firstOrNull;
    } else {
      return null;
    }
  }

  static ImageObject? getWorstThumbnail(List<ImageObject>? images) {
    if (images != null && images.isNotEmpty) {
      List<ImageObject> imgs = List.from(images);
      imgs.sort((a, b) {
        return (a.width * a.height).compareTo(b.width * b.height);
      });

      return imgs[0];
    } else {
      return null;
    }
  }
}
