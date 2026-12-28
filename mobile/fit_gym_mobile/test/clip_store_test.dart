import 'dart:io';
import 'dart:typed_data';

import 'package:fit_gym_mobile/features/ai/camera_pixels.dart';
import 'package:fit_gym_mobile/features/ai/clip_store.dart';
import 'package:fit_gym_mobile/features/ai/video_analysis.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_frames/video_frames.dart';

void main() {
  late Directory root, temp;
  late ClipStore store;
  setUp(() async {
    root = await Directory.systemTemp.createTemp('fitgym_clips');
    temp = await Directory.systemTemp.createTemp('fitgym_temp');
    store = ClipStore(root: root);
  });
  tearDown(() async {
    await root.delete(recursive: true);
    await temp.delete(recursive: true);
  });

  test(
    'a saved clip is found by its check and leaves the original alone',
    () async {
      final video = File('${temp.path}/member.mp4')
        ..writeAsBytesSync([1, 2, 3]);
      expect(await store.ids(), isEmpty);
      await store.save(video.path, 41);
      expect(await store.ids(), {41});
      expect((await store.find(41))!.readAsBytesSync(), [1, 2, 3]);
      expect(await store.find(42), isNull);
      expect(video.existsSync(), isTrue);
    },
  );

  test('an old video uploaded today is kept for 14 days from today', () async {
    final video = File('${temp.path}/member.mp4')..writeAsBytesSync([1]);
    await video.setLastModified(DateTime(2026, 1, 1));
    await store.save(video.path, 1);
    await store.clean(temp: temp);
    expect(await store.ids(), {1});
    expect(video.lastModifiedSync(), DateTime(2026, 1, 1));
  });

  test('clips go after 14 days, not before', () async {
    final video = File('${temp.path}/member.mp4')..writeAsBytesSync([1]);
    await store.save(video.path, 1);
    final saved = (await (await store.find(1))!.stat()).modified;
    await store.clean(now: saved.add(const Duration(days: 13)), temp: temp);
    expect(await store.ids(), {1});
    await store.clean(now: saved.add(const Duration(days: 15)), temp: temp);
    expect(await store.ids(), isEmpty);
  });

  test(
    'cleaning removes left recordings and nothing else in the temp folder',
    () async {
      final left = File('${temp.path}/camera_desktop_video_7765.mp4')
        ..writeAsBytesSync([1]);
      final others = [
        File('${temp.path}/holiday.mp4')..writeAsBytesSync([1]),
        File('${temp.path}/camera_desktop_video_note.mp4')
          ..writeAsBytesSync([1]),
      ];
      await store.clean(temp: temp);
      expect(left.existsSync(), isFalse);
      expect(others.every((f) => f.existsSync()), isTrue);
    },
  );

  test('a 60 fps video is judged on as many frames as a 30 fps one', () {
    int taken(int fps) {
      final pacer = FramePacer();
      return [for (var i = 0; i < fps * 10; i++) pacer.take(i * 1000000 ~/ fps)]
          .where((t) => t)
          .length;
    }

    expect(taken(30), 300);
    expect(taken(60), closeTo(300, 2));
    expect(taken(15), 150);
    expect(taken(120), closeTo(300, 2));
  });

  test('replay pictures get smaller for longer clips', () {
    expect(replayShortSide(150, 4 / 3), 480);
    expect(replayShortSide(1200, 4 / 3), inInclusiveRange(200, 260));
    expect(replayShortSide(5000, 16 / 9), 180);
  });

  test('a phone video turned 90 degrees comes out upright', () {
    // One row of blue then red; turned clockwise, blue is on top.
    final frame = VideoFrame(
      timestampMicroseconds: 0,
      width: 2,
      height: 1,
      layout: VideoPixelLayout.bgra,
      planes: [
        VideoPlane(
          Uint8List.fromList([255, 0, 0, 255, 0, 0, 255, 255]),
          bytesPerRow: 8,
          bytesPerPixel: 4,
        ),
      ],
    );
    final up = uprightVideoFrame(frame, 90);
    expect((up.width, up.height), (1, 2));
    expect(up.bytes, [255, 0, 0, 255, 0, 0, 255, 255]);
  });
}
