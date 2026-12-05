import 'package:clipious/utils/models/image_object.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ImageObject.proxyAuthorImageUrl', () {
    test('proxies supported profile image hosts through the instance', () {
      for (final host in [
        'yt3.googleusercontent.com',
        'yt3.ggpht.com',
        'lh3.googleusercontent.com',
      ]) {
        expect(
          ImageObject.proxyAuthorImageUrl(
            'https://$host/abc/avatar.jpg?size=64',
            useProxy: true,
            instanceUrl: 'https://invidious.example/base/',
          ),
          'https://invidious.example/base/ggpht/abc/avatar.jpg?size=64',
        );
      }

      expect(
        ImageObject.proxyAuthorImageUrl(
          'https://lh3.googleusercontent.com/abc/avatar.jpg',
          useProxy: true,
          instanceUrl: 'https://invidious.example',
        ),
        'https://invidious.example/ggpht/abc/avatar.jpg',
      );
    });

    test('leaves URLs unchanged when proxying is disabled or not applicable',
        () {
      const imageUrl = 'https://yt3.googleusercontent.com/abc/avatar.jpg';

      expect(
        ImageObject.proxyAuthorImageUrl(
          imageUrl,
          useProxy: false,
          instanceUrl: 'https://invidious.example',
        ),
        imageUrl,
      );
      expect(
        ImageObject.proxyAuthorImageUrl(
          imageUrl,
          useProxy: true,
        ),
        imageUrl,
      );
      expect(
        ImageObject.proxyAuthorImageUrl(
          'https://example.com/abc/avatar.jpg',
          useProxy: true,
          instanceUrl: 'https://invidious.example',
        ),
        'https://example.com/abc/avatar.jpg',
      );
      expect(
        ImageObject.proxyAuthorImageUrl(
          'https://yt3.googleusercontent.com.attacker.example/avatar.jpg',
          useProxy: true,
          instanceUrl: 'https://invidious.example',
        ),
        'https://yt3.googleusercontent.com.attacker.example/avatar.jpg',
      );
    });
  });
}
