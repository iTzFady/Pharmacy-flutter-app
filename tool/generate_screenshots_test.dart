import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy/constants/app_constants.dart';
import 'package:pharmacy/screens/home_screen.dart';
import 'package:pharmacy/theme/app_theme.dart';

import 'demo_inventory_view_model.dart';

Future<void> _capture(
  WidgetTester tester, {
  required Size size,
  required String output,
  double pixelRatio = 2,
}) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));

  final key = GlobalKey();
  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child ?? const SizedBox.shrink(),
      ),
      home: RepaintBoundary(
        key: key,
        child: HomeScreen(
          viewModel: DemoInventoryViewModel(),
          displayName: 'د. فادي',
        ),
      ),
    ),
  );

  await tester.pump();
  await tester.runAsync(() async {
    final context = tester.element(find.byType(HomeScreen));
    await precacheImage(const AssetImage(AppConstants.backgroundImage), context);
  });
  await tester.pump(const Duration(milliseconds: 250));

  final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: pixelRatio);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    final webpFile = File(output);
    final tempPng = File('${output}.tmp.png');
    await webpFile.parent.create(recursive: true);
    await tempPng.writeAsBytes(data!.buffer.asUint8List());
    try {
      await _encodeWebp(tempPng.path, webpFile.path);
    } finally {
      if (await tempPng.exists()) await tempPng.delete();
    }
  });
}

Future<void> _encodeWebp(String pngPath, String webpPath) async {
  final candidates = <List<String>>[
    ['cwebp', '-quiet', '-q', '86', '-m', '6', pngPath, '-o', webpPath],
    ['/opt/homebrew/bin/cwebp', '-quiet', '-q', '86', '-m', '6', pngPath, '-o', webpPath],
  ];
  Object? lastError;
  for (final command in candidates) {
    try {
      final result = await Process.run(command.first, command.sublist(1));
      if (result.exitCode == 0) return;
      lastError = result.stderr;
    } catch (error) {
      lastError = error;
    }
  }
  throw StateError(
    'Could not encode $webpPath as WebP. Install cwebp first (brew install webp). '
    'Last error: $lastError',
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final cairo = FontLoader('Cairo');
    for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold', 'Black']) {
      cairo.addFont(rootBundle.load('assets/fonts/Cairo-$weight.ttf'));
    }
    await cairo.load();

    final icons = FontLoader('MaterialIcons');
    icons.addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
  });

  testWidgets('capture mobile dashboard', (tester) async {
    await _capture(
      tester,
      size: const Size(430, 932),
      output: 'docs/screenshots/dashboard-mobile.webp',
    );
  });

  testWidgets('capture desktop dashboard', (tester) async {
    await _capture(
      tester,
      size: const Size(1280, 900),
      output: 'docs/screenshots/dashboard-desktop.webp',
      pixelRatio: 1.5,
    );
  });
}
