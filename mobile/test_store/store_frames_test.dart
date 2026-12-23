// Marketing frames, feature graphic and store icons, composed by Flutter from
// the raw screenshots (store_screenshots_test.dart must run first) and the
// app's existing icon. Captions describe features that exist in the app.
//
//   flutter test test_store/store_frames_test.dart

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'store_screenshots_test.dart' show shots, Shot, outDir;

const green = Color(0xFF116B4D);
const greenLight = Color(0xFF1B9A70);
const soft = Color(0xFFDDF3E8);
const iconPath = 'ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-1024x1024@1x.png';

class Frame {
  const Frame(this.id, this.raw, this.w, this.h, this.dpr);
  final String id; // output folder
  final String raw; // raw screenshot folder
  final int w, h;
  final double dpr;
}

const frames = [
  Frame('google-play-phone', 'android-phone', 1080, 1920, 2.625),
  Frame('iphone-6.9', 'iphone-6.9', 1320, 2868, 3),
  Frame('iphone-6.5', 'iphone-6.5', 1284, 2778, 3),
  Frame('ipad-13', 'ipad-13', 2048, 2732, 2),
];

Future<void> loadFonts() async {
  final loader = FontLoader('IBMPlexSansArabic');
  for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
    loader.addFont(rootBundle.load('assets/fonts/IBMPlexSansArabic-$w.ttf'));
  }
  await loader.load();
}

TextStyle ts(double size, FontWeight w, Color c, {double height = 1.3}) =>
    TextStyle(fontFamily: 'IBMPlexSansArabic', fontSize: size, fontWeight: w, color: c, height: height);

Future<void> render(WidgetTester t, Widget child, int w, int h, double dpr, String path) async {
  t.view.physicalSize = Size(w.toDouble(), h.toDouble());
  t.view.devicePixelRatio = dpr;
  addTearDown(t.view.reset);
  final key = GlobalKey();
  await t.pumpWidget(Directionality(
    textDirection: TextDirection.ltr,
    child: MediaQuery(
      data: MediaQueryData(size: Size(w / dpr, h / dpr), devicePixelRatio: dpr),
      child: RepaintBoundary(key: key, child: child),
    ),
  ));
  await t.pump();
  await t.runAsync(() async {
    final b = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final img = await b.toImage(pixelRatio: dpr);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    File(path)
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

// Images are decoded in real async up front: an image provider started inside
// the test fake-async zone never completes.
Future<ui.Image> decode(WidgetTester t, String path) async => (await t.runAsync(() async {
      final codec = await ui.instantiateImageCodec(File(path).readAsBytesSync());
      return (await codec.getNextFrame()).image;
    }))!;

Widget framed(Shot s, Frame f, String lang, ui.Image shot) {
  final ar = lang == 'ar';
  final w = f.w / f.dpr, h = f.h / f.dpr;
  final tablet = w > 700;
  return Container(
    width: w,
    height: h,
    decoration: const BoxDecoration(
      gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [green, greenLight]),
    ),
    child: Column(children: [
      SizedBox(height: h * 0.055),
      Padding(
        padding: EdgeInsets.symmetric(horizontal: w * 0.08),
        child: Text(ar ? s.titleAr : s.titleEn,
            textAlign: TextAlign.center,
            textDirection: ar ? TextDirection.rtl : TextDirection.ltr,
            style: ts(tablet ? 46 : 27, FontWeight.w700, Colors.white)),
      ),
      SizedBox(height: h * 0.035),
      Expanded(
        child: Align(
          alignment: Alignment.topCenter,
          child: FractionallySizedBox(
            widthFactor: tablet ? 0.78 : 0.82,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(tablet ? 28 : 30),
                border: Border.all(color: Colors.white, width: tablet ? 8 : 7),
                boxShadow: const [BoxShadow(color: Color(0x55000000), blurRadius: 30, offset: Offset(0, 12))],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(tablet ? 21 : 23),
                child: RawImage(image: shot, fit: BoxFit.cover, alignment: Alignment.topCenter),
              ),
            ),
          ),
        ),
      ),
    ]),
  );
}

Widget icon(ui.Image img, {double size = 512}) => RawImage(image: img, width: size, height: size, fit: BoxFit.cover);

Widget featureGraphic(ui.Image img) => Container(
      width: 1024,
      height: 500,
      decoration: const BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [green, greenLight]),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 72),
      child: Row(children: [
        ClipRRect(borderRadius: BorderRadius.circular(56), child: icon(img, size: 240)),
        const SizedBox(width: 64),
        Expanded(
          child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text('حياة لغيرك', textDirection: TextDirection.rtl, style: ts(78, FontWeight.w700, Colors.white, height: 1.15)),
            const SizedBox(height: 4),
            Text('Life for Others', style: ts(34, FontWeight.w600, soft)),
            const SizedBox(height: 26),
            Text('تبرّع بأدويتك الزائدة، أو اطلب دواءك مجانًا',
                textDirection: TextDirection.rtl, textAlign: TextAlign.right, style: ts(28, FontWeight.w500, Colors.white)),
            const SizedBox(height: 6),
            Text('بمراجعة صيدلي مرخّص', textDirection: TextDirection.rtl, style: ts(24, FontWeight.w400, soft)),
          ]),
        ),
      ]),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFonts);

  for (final lang in const ['ar', 'en']) {
    for (final f in frames) {
      for (final s in shots) {
        testWidgets('frame $lang ${f.id} ${s.id}', (t) async {
          final shot = await decode(t, '$outDir/screens/$lang/${f.raw}/${s.id}.png');
          await render(t, framed(s, f, lang, shot), f.w, f.h, f.dpr, '$outDir/framed/$lang/${f.id}/${s.id}.png');
        });
      }
    }
  }

  testWidgets('google play icon 512', (t) async {
    await render(t, icon(await decode(t, iconPath)), 512, 512, 1, '$outDir/icons/app-icon-512.png');
  });
  testWidgets('app store icon 1024', (t) async {
    await render(t, icon(await decode(t, iconPath), size: 1024), 1024, 1024, 1, '$outDir/icons/app-icon-1024.png');
  });
  testWidgets('feature graphic 1024x500', (t) async {
    await render(t, featureGraphic(await decode(t, iconPath)), 1024, 500, 1, '$outDir/feature-graphic-1024x500.png');
  });
}
