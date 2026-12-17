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
    final file = File(output);
    await file.parent.create(recursive: true);
    await file.writeAsBytes(data!.buffer.asUint8List());
  });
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
      output: 'docs/screenshots/dashboard-mobile.png',
    );
  });

  testWidgets('capture desktop dashboard', (tester) async {
    await _capture(
      tester,
      size: const Size(1280, 900),
      output: 'docs/screenshots/dashboard-desktop.png',
      pixelRatio: 1.5,
    );
  });
}
