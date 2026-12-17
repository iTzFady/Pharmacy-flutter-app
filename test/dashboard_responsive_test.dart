import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy/screens/home_screen.dart';
import 'package:pharmacy/theme/app_theme.dart';

import '../tool/demo_inventory_view_model.dart';

void main() {
  testWidgets('dashboard counters stay in one row on narrow screens', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: HomeScreen(
          viewModel: DemoInventoryViewModel(),
          displayName: 'Test',
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    final available = tester.getTopLeft(find.byKey(const ValueKey('stat-available')));
    final attention = tester.getTopLeft(find.byKey(const ValueKey('stat-attention')));
    final out = tester.getTopLeft(find.byKey(const ValueKey('stat-out')));

    expect((available.dy - attention.dy).abs(), lessThan(2));
    expect((attention.dy - out.dy).abs(), lessThan(2));
    expect(available.dx, isNot(attention.dx));
    expect(attention.dx, isNot(out.dx));
  });

  testWidgets('dashboard renders in dark theme without overflow', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: HomeScreen(
          viewModel: DemoInventoryViewModel(),
          displayName: 'Test',
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    expect(tester.takeException(), isNull);
    expect(find.text('متاح'), findsWidgets);
  });
}
