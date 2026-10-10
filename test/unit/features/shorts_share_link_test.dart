import 'package:flutter_test/flutter_test.dart';
import 'package:dramamei/features/shorts/application/shorts_share_link.dart';

void main() {
  test('share text does not invent a public playback link', () {
    final text = shortShareText(
      seriesTitle: 'A / B',
      episodeOrder: 1,
      seriesId: 's1',
      episodeId: 'e1',
    );
    expect(text, contains('A / B'));
    expect(text, isNot(contains('https://')));
    expect(text, isNot(contains('http://')));
  });

  test('shares DramaMei text without an unapproved upstream domain', () {
    final text = shortShareText(
      seriesTitle: 'Save Me',
      episodeOrder: 7,
      seriesId: 's1',
      episodeId: 'e7',
    );

    expect(text, contains('Save Me'));
    expect(text, contains('EP.7'));
    expect(text, contains('DramaMei'));
    expect(text, isNot(contains('https://')));
    expect(text, isNot(contains('http://')));
  });

  test('Arabic share text uses the Arabic brand', () {
    expect(
      shortShareText(
        seriesTitle: 'حكاية',
        episodeOrder: 7,
        seriesId: 's1',
        episodeId: 'e7',
        arabic: true,
      ),
      contains('دراما مي'),
    );
  });
}
