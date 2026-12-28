import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:fit_gym_mobile/core/network/api_client.dart';
import 'package:fit_gym_mobile/core/ui/fit_theme.dart';
import 'package:fit_gym_mobile/features/face/door_scanner_page.dart';
import 'package:fit_gym_mobile/features/face/face_enroll_page.dart';
import 'package:fit_gym_mobile/features/face/face_settings_page.dart';
import 'package:fit_gym_mobile/features/face/face_source.dart';
import 'package:fit_gym_mobile/features/home/check_in_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class _FakeFaceSource implements FaceSource {
  _FakeFaceSource({this.startGate});
  final Completer<void>? startGate;
  final _out = StreamController<FaceSignal>.broadcast();
  bool started = false, stopped = false;
  int captures = 0;

  void emit(int faces, double blink) => _out.add(FaceSignal(faces, blink));

  /// One person looking at the camera and blinking once.
  void blink() {
    emit(1, 0.05);
    emit(1, 0.9);
    emit(1, 0.05);
  }

  @override
  Stream<FaceSignal> get signals => _out.stream;
  @override
  Future<void> start() async {
    if (startGate != null) await startGate!.future;
    started = true;
  }

  @override
  Future<void> stop() async => stopped = true;
  @override
  Widget? preview() => const SizedBox(key: ValueKey('fake-camera-preview'));
  @override
  Future<Uint8List> capture() async => Uint8List.fromList([1, 2, ++captures]);
}

class _Server {
  _Server({this.enrollError});
  final String? enrollError;
  final requests = <http.Request>[];
  var enrolled = true;

  Future<ApiClient> client() async {
    final api = ApiClient(
      client: MockClient((request) async {
        requests.add(request);
        final path = request.url.path;
        if (path == '/api/auth/login') {
          return http.Response('{"accessToken":"t"}', 200);
        }
        if (path == '/api/member/face') {
          if (request.method == 'DELETE') {
            enrolled = false;
            return http.Response('', 204);
          }
          if (request.method == 'POST' && enrollError != null) {
            return http.Response.bytes(
              utf8.encode(jsonEncode({'message': enrollError})),
              400,
            );
          }
          return http.Response(
            jsonEncode({
              'enrolled': enrolled,
              'consentActive': enrolled,
              'enrolledAt': enrolled ? '2026-12-02T10:00:00Z' : null,
            }),
            200,
          );
        }
        if (path == '/api/gate/face') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          return http.Response.bytes(
            utf8.encode(
              jsonEncode(
                body['image'] == base64Encode([1, 2, 1])
                    ? {
                        'allowOpen': true,
                        'memberName': 'Hội viên mẫu',
                        'checkInId': 5,
                      }
                    : {
                        'allowOpen': false,
                        'message': 'Không nhận ra khuôn mặt.',
                      },
              ),
            ),
            200,
          );
        }
        return http.Response('not found', 404);
      }),
    );
    await api.login('m', 'p');
    return api;
  }
}

void _size(WidgetTester tester) {
  tester.view.physicalSize = const Size(393, 852);
  tester.view.devicePixelRatio = 1;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}

Future<bool? Function()> _open(WidgetTester tester, Widget page) async {
  bool? result;
  await tester.pumpWidget(
    MaterialApp(
      theme: buildFitTheme(),
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () async => result = await Navigator.push<bool>(
              context,
              MaterialPageRoute(builder: (_) => page),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
  return () => result;
}

void main() {
  group('BlinkDetector', () {
    test('open, closed, open again passes', () {
      final d = BlinkDetector();
      for (final b in [0.05, 0.9, 0.05]) {
        d.add(FaceSignal(1, b));
      }
      expect(d.passed, isTrue);
    });

    test(
      'eyes closed from the start, a still photo or no face do not pass',
      () {
        final closedFirst = BlinkDetector()
          ..add(const FaceSignal(1, 0.9))
          ..add(const FaceSignal(1, 0.05));
        expect(closedFirst.passed, isFalse);
        final still = BlinkDetector();
        for (var i = 0; i < 10; i++) {
          still.add(const FaceSignal(1, 0.1));
        }
        expect(still.passed, isFalse);
        final nobody = BlinkDetector();
        for (final b in [0.05, 0.9, 0.05]) {
          nobody.add(FaceSignal(0, b));
        }
        expect(nobody.passed, isFalse);
      },
    );
  });

  group('FaceGuide', () {
    test('only a close face in the oval counts', () {
      // Person at the door, centred.
      expect(FaceGuide.holds(0.38, 0.62, 0.25, 0.7), isTrue);
      // Bystander at the edge of the frame.
      expect(FaceGuide.holds(0.02, 0.2, 0.3, 0.6), isFalse);
      // Someone far behind, centred but small.
      expect(FaceGuide.holds(0.46, 0.54, 0.4, 0.52), isFalse);
    });

    test('crop keeps the pixels inside the guide box', () {
      const w = 40, h = 30, row = w * 4 + 8; // padded rows like a real camera
      final frame = Uint8List(row * h);
      for (var y = 0; y < h; y++) {
        for (var x = 0; x < w; x++) {
          frame[y * row + x * 4] = x;
          frame[y * row + x * 4 + 1] = y;
        }
      }
      final b = FaceGuide.box(w, h);
      final out = FaceGuide.cropBgra(frame, w, h, row);
      expect(out.length, b.width * b.height * 4);
      expect(out[0], b.left);
      expect(out[1], b.top);
      final last = out.length - 4;
      expect(out[last], b.left + b.width - 1);
      expect(out[last + 1], b.top + b.height - 1);
    });
  });

  testWidgets('declining face consent never opens the camera', (tester) async {
    _size(tester);
    final source = _FakeFaceSource();
    final server = _Server();
    final result = await _open(
      tester,
      FaceEnrollPage(
        apiClient: await server.client(),
        source: source,
        firstRun: true,
      ),
    );
    expect(find.text('Đồng ý và đăng ký khuôn mặt'), findsOneWidget);
    await tester.ensureVisible(find.text('Tôi không đồng ý'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tôi không đồng ý'));
    await tester.pumpAndSettle();
    expect(source.started, isFalse);
    expect(result(), isFalse);
    expect(
      server.requests.where(
        (r) => r.method == 'POST' && r.url.path == '/api/member/face',
      ),
      isEmpty,
    );
  });

  testWidgets('a blink captures three photos and enrols them', (tester) async {
    _size(tester);
    final source = _FakeFaceSource();
    final server = _Server();
    final result = await _open(
      tester,
      FaceEnrollPage(apiClient: await server.client(), source: source),
    );
    await tester.tap(find.text('Đồng ý và đăng ký khuôn mặt'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(source.started, isTrue);
    expect(find.textContaining('nháy mắt'), findsWidgets);
    source.blink();
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    final post = server.requests.singleWhere(
      (r) => r.method == 'POST' && r.url.path == '/api/member/face',
    );
    final body = jsonDecode(post.body) as Map<String, dynamic>;
    expect(body['images'], hasLength(3));
    expect(body['consentVersion'], 'FITGYM-FACE-CONSENT-001');
    expect(source.stopped, isTrue);
    expect(find.text('Đã đăng ký khuôn mặt'), findsOneWidget);
    await tester.tap(find.text('Tiếp tục'));
    await tester.pumpAndSettle();
    expect(result(), isTrue);
  });

  testWidgets('a server rejection is shown with a retry', (tester) async {
    _size(tester);
    final source = _FakeFaceSource();
    final server = _Server(enrollError: 'Ảnh 2: không thấy khuôn mặt.');
    final result = await _open(
      tester,
      FaceEnrollPage(
        apiClient: await server.client(),
        source: source,
        firstRun: true,
      ),
    );
    expect(find.byKey(const ValueKey('face-guide')), findsNothing);
    await tester.tap(find.text('Đồng ý và đăng ký khuôn mặt'));
    await tester.pump();
    source.blink();
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('Ảnh 2: không thấy khuôn mặt.'), findsOneWidget);
    expect(find.text('Chụp lại'), findsOneWidget);
    expect(find.byKey(const ValueKey('face-guide')), findsOneWidget);
    // Even on the first run the member can leave after a failure.
    await tester.tap(find.text('Để sau, dùng mã QR'));
    await tester.pumpAndSettle();
    expect(result(), isFalse);
  });

  testWidgets('face settings delete the data after confirmation', (
    tester,
  ) async {
    _size(tester);
    final server = _Server();
    await _open(
      tester,
      FaceSettingsPage(
        apiClient: await server.client(),
        sourceFactory: _FakeFaceSource.new,
      ),
    );
    expect(find.text('Đã đăng ký'), findsOneWidget);
    await tester.tap(find.text('Xóa dữ liệu khuôn mặt'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Xóa'));
    await tester.pumpAndSettle();
    expect(server.requests.any((r) => r.method == 'DELETE'), isTrue);
    expect(find.text('Chưa đăng ký'), findsOneWidget);
  });

  for (final enrolled in [true, false]) {
    testWidgets(
      'check-in chooser → face scan opens the simulator (enrolled: $enrolled)',
      (tester) async {
        _size(tester);
        final api = await (_Server()..enrolled = enrolled).client();
        await tester.pumpWidget(
          MaterialApp(
            theme: buildFitTheme(),
            home: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () => showCheckInChooser(
                    context,
                    api,
                    sourceFactory: _FakeFaceSource.new,
                    gateKey: 'k' * 32,
                  ),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();
        expect(find.text('Mã QR'), findsOneWidget);
        await tester.tap(find.text('Quét khuôn mặt'));
        await tester.pumpAndSettle();
        if (enrolled) {
          expect(find.text('Máy check-in (mô phỏng)'), findsOneWidget);
        } else {
          // Not enrolled yet: the face screen, to enrol first.
          expect(find.text('Chưa đăng ký'), findsOneWidget);
          expect(find.text('Đăng ký khuôn mặt'), findsOneWidget);
        }
        await tester.pumpWidget(const SizedBox());
      },
    );
  }

  testWidgets('door scanner lets a recognised member in', (tester) async {
    _size(tester);
    final source = _FakeFaceSource();
    final server = _Server();
    await tester.pumpWidget(
      MaterialApp(
        theme: buildFitTheme(),
        home: DoorScannerPage(
          apiClient: await server.client(),
          source: source,
          gateKey: 'k' * 32,
        ),
      ),
    );
    await tester.pump();
    expect(source.started, isTrue);
    expect(find.byKey(const ValueKey('face-guide')), findsOneWidget);
    expect(find.text('Đưa khuôn mặt vào khung rồi nháy mắt'), findsOneWidget);
    source.blink();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    final gate = server.requests.singleWhere(
      (r) => r.url.path == '/api/gate/face',
    );
    expect(gate.headers['X-FitGym-Gate-Key'], 'k' * 32);
    expect((jsonDecode(gate.body) as Map)['eventId'], hasLength(32));
    expect(find.text('Mời vào'), findsOneWidget);
    expect(find.text('Hội viên mẫu'), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
    expect(find.text('Mời vào'), findsNothing);
    source.blink();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Không nhận ra khuôn mặt.'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('door scanner without a device key explains the setup', (
    tester,
  ) async {
    _size(tester);
    final source = _FakeFaceSource();
    await tester.pumpWidget(
      MaterialApp(
        theme: buildFitTheme(),
        home: DoorScannerPage(
          apiClient: await _Server().client(),
          source: source,
          gateKey: '',
        ),
      ),
    );
    await tester.pump();
    expect(find.textContaining('FITGYM_GATE_KEY'), findsOneWidget);
    expect(source.started, isFalse);
  });

  testWidgets(
    'leaving FaceEnrollPage while camera is starting still stops the camera',
    (tester) async {
      _size(tester);
      final gate = Completer<void>();
      final source = _FakeFaceSource(startGate: gate);
      await _open(
        tester,
        FaceEnrollPage(apiClient: await _Server().client(), source: source),
      );
      await tester.tap(find.text('Đồng ý và đăng ký khuôn mặt'));
      await tester.pump();
      // Leave the page before start() completes.
      await tester.pumpWidget(const SizedBox());
      expect(source.stopped, isFalse);
      gate.complete();
      await tester.pump();
      expect(source.stopped, isTrue);
    },
  );

  testWidgets(
    'FaceEnrollPage hides preview when saving fails and restores it on retry',
    (tester) async {
      _size(tester);
      final source = _FakeFaceSource();
      final server = _Server(
        enrollError: 'Khuôn mặt này đã được đăng ký cho một tài khoản hội viên khác.',
      );
      await _open(
        tester,
        FaceEnrollPage(apiClient: await server.client(), source: source),
      );
      await tester.tap(find.text('Đồng ý và đăng ký khuôn mặt'));
      await tester.pump();
      expect(find.byKey(const ValueKey('fake-camera-preview')), findsOneWidget);

      source.blink();
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      expect(find.textContaining('đã được đăng ký'), findsOneWidget);
      expect(find.byKey(const ValueKey('fake-camera-preview')), findsNothing);
      expect(source.stopped, isTrue);

      await tester.tap(find.text('Chụp lại'));
      await tester.pump();
      expect(find.byKey(const ValueKey('fake-camera-preview')), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    },
  );
}
