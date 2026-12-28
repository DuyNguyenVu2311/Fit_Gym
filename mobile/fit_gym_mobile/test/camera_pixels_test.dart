import 'dart:typed_data';

// ignore: depend_on_referenced_packages, the only way to build a CameraImage
import 'package:camera_platform_interface/camera_platform_interface.dart';
import 'package:camera/camera.dart';
import 'package:fit_gym_mobile/features/ai/camera_pixels.dart';
import 'package:flutter_test/flutter_test.dart';

CameraImage _yuv(List<int> luma, {int cb = 128, int cr = 128}) {
  CameraImagePlane plane(List<int> b, int row, int step) => CameraImagePlane(
    bytes: Uint8List.fromList(b),
    bytesPerRow: row,
    bytesPerPixel: step,
  );
  return CameraImage.fromPlatformInterface(
    CameraImageData(
      format: const CameraImageFormat(ImageFormatGroup.yuv420, raw: 35),
      width: 4,
      height: 2,
      planes: [
        plane(luma, 5, 1), // one padding byte per row
        plane([cb, 0, cb], 4, 2),
        plane([cr, 0, cr], 4, 2),
      ],
    ),
  );
}

void main() {
  // 1 2 3 4
  // 5 6 7 8
  const luma = [1, 2, 3, 4, 0, 5, 6, 7, 8, 0];
  List<int> blue(BgraImage i) => [
    for (var o = 0; o < i.bytes.length; o += 4) i.bytes[o],
  ];

  test('turns sensor frames upright and skips row padding', () {
    final right = toUprightBgra(_yuv(luma), 90);
    expect((right.width, right.height, right.bytesPerRow), (2, 4, 8));
    expect(blue(right), [5, 1, 6, 2, 7, 3, 8, 4]);
    expect(blue(toUprightBgra(_yuv(luma), 270)), [4, 8, 3, 7, 2, 6, 1, 5]);
    expect(blue(toUprightBgra(_yuv(luma), 180)), [8, 7, 6, 5, 4, 3, 2, 1]);
    expect(blue(toUprightBgra(_yuv(luma), 0)), [1, 2, 3, 4, 5, 6, 7, 8]);
  });

  test('converts colour: high Cr is red, in BGRA order', () {
    final px = toUprightBgra(
      _yuv(List.filled(10, 76), cb: 85, cr: 255),
      0,
    ).bytes;
    expect(px[0], lessThan(5));
    expect(px[1], lessThan(5));
    expect(px[2], greaterThan(250));
    expect(px[3], 255);
  });
}
