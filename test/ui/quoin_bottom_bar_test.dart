import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:quoin/src/core/theme/quoin_colors.dart';
import 'package:quoin/src/core/theme/quoin_icons.dart';
import 'package:quoin/src/core/theme/quoin_theme.dart';
import 'package:quoin/src/ui/organisms/quoin_bar_surface.dart';
import 'package:quoin/src/ui/organisms/quoin_bottom_bar.dart';

const _labels = ['Inicio', 'Cartera', 'Análisis', 'Ajustes'];

Widget _bar({
  bool reduceMotion = false,
  QuoinBarActionPlacement placement = QuoinBarActionPlacement.trailing,
  QuoinBarStyle style = QuoinBarStyle.glass,
  ThemeData? theme,
}) {
  var current = 0;
  return MaterialApp(
    theme: theme ?? quoinDarkTheme,
    home: MediaQuery(
      data: MediaQueryData(disableAnimations: reduceMotion),
      child: StatefulBuilder(
        builder: (context, setState) => Scaffold(
          bottomNavigationBar: QuoinBottomBar(
            items: [
              for (final label in _labels)
                QuoinBarItem(icon: QuoinIcons.home, label: label),
            ],
            currentIndex: current,
            onSelected: (i) => setState(() => current = i),
            addIcon: QuoinIcons.add,
            addLabel: 'Importar CSV',
            onAdd: () {},
            placement: placement,
            style: style,
          ),
        ),
      ),
    ),
  );
}

double _pillX(WidgetTester tester) => tester
    .getCenter(
      find.descendant(
        of: find.byType(PositionedDirectional),
        matching: find.byType(DecoratedBox),
      ),
    )
    .dx;

void main() {
  testWidgets('the pill springs under the tapped tab', (tester) async {
    await tester.pumpWidget(_bar());
    await tester.tap(find.text('Ajustes'));
    await tester.pump(const Duration(milliseconds: 50));
    final target = tester.getCenter(find.text('Ajustes')).dx;
    expect(_pillX(tester), lessThan(target - 1), reason: 'still moving');
    await tester.pumpAndSettle();
    expect(_pillX(tester), moreOrLessEquals(target, epsilon: 0.5));
  });

  testWidgets('with reduce motion the pill jumps', (tester) async {
    await tester.pumpWidget(_bar(reduceMotion: true));
    await tester.tap(find.text('Análisis'));
    await tester.pump();
    expect(
      _pillX(tester),
      moreOrLessEquals(
        tester.getCenter(find.text('Análisis')).dx,
        epsilon: 0.5,
      ),
    );
  });

  testWidgets('a tab scales while pressed and clicks on tap', (tester) async {
    final haptics = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'HapticFeedback.vibrate') {
          haptics.add(call.arguments);
        }
        return null;
      },
    );
    await tester.pumpWidget(_bar());
    final scale = find.ancestor(
      of: find.text('Cartera'),
      matching: find.byType(AnimatedScale),
    );

    final gesture = await tester.startGesture(
      tester.getCenter(find.text('Cartera')),
    );
    await tester.pumpAndSettle();
    expect(tester.widget<AnimatedScale>(scale).scale, 0.92);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(tester.widget<AnimatedScale>(scale).scale, 1);
    expect(haptics, ['HapticFeedbackType.selectionClick']);
  });

  group('the add button', () {
    Rect pill(WidgetTester tester) => tester.getRect(
      find.byWidgetPredicate((w) => w is QuoinBarSurface && w.child is Padding),
    );
    Rect add(WidgetTester tester) =>
        tester.getRect(find.byTooltip('Importar CSV'));
    List<double> tabWidths(WidgetTester tester) => [
      for (final label in _labels)
        tester
            .getRect(
              find
                  .ancestor(
                    of: find.text(label),
                    matching: find.byType(Expanded),
                  )
                  .first,
            )
            .width,
    ];

    testWidgets('trails the pill as a circle as high as it, a gap away', (
      tester,
    ) async {
      await tester.pumpWidget(_bar());
      final p = pill(tester);
      final a = add(tester);
      expect(a.height, QuoinBarSurface.height);
      expect(a.width, a.height);
      expect(a.top, p.top);
      expect(a.left - p.right, QuoinBottomBar.gap);
      expect(tabWidths(tester).toSet(), hasLength(1), reason: 'equal tabs');
    });

    testWidgets('can lead the pill', (tester) async {
      await tester.pumpWidget(_bar(placement: QuoinBarActionPlacement.leading));
      expect(pill(tester).left - add(tester).right, QuoinBottomBar.gap);
    });

    testWidgets('can sit above the end of the pill', (tester) async {
      await tester.pumpWidget(_bar(placement: QuoinBarActionPlacement.above));
      final p = pill(tester);
      final a = add(tester);
      expect(p.top - a.bottom, QuoinBottomBar.gap);
      expect(a.right, p.right);
    });

    testWidgets('can sit inside the pill, between the middle tabs', (
      tester,
    ) async {
      await tester.pumpWidget(_bar(placement: QuoinBarActionPlacement.center));
      final a = add(tester);
      expect(pill(tester).contains(a.center), isTrue);
      expect(a.left, greaterThan(tester.getCenter(find.text('Cartera')).dx));
      expect(a.right, lessThan(tester.getCenter(find.text('Análisis')).dx));
    });
  });

  group('the plain bar', () {
    final glassWidgets = find.byWidgetPredicate(
      (w) => w is AdaptiveLiquidGlassLayer || w is GlassContainer,
    );
    Rect pill(WidgetTester tester) => tester.getRect(
      find.byWidgetPredicate((w) => w is QuoinBarSurface && w.child is Padding),
    );
    Rect add(WidgetTester tester) =>
        tester.getRect(find.byTooltip('Importar CSV'));

    testWidgets('runs none of the glass widgets', (tester) async {
      await tester.pumpWidget(_bar());
      expect(glassWidgets, findsWidgets, reason: 'glass, for contrast');
      await tester.pumpWidget(_bar(style: QuoinBarStyle.plain));
      expect(glassWidgets, findsNothing);
    });

    testWidgets('keeps the size and place of the glass bar', (tester) async {
      await tester.pumpWidget(_bar());
      final (glassPill, glassAdd) = (pill(tester), add(tester));
      await tester.pumpWidget(_bar(style: QuoinBarStyle.plain));
      expect(pill(tester), glassPill);
      expect(add(tester), glassAdd);
      expect(add(tester).height, QuoinBarSurface.height);
    });

    testWidgets('keeps the labels, tooltip and selection for screen readers', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(_bar(style: QuoinBarStyle.plain));
      for (final label in _labels) {
        expect(find.bySemanticsLabel(label), findsOneWidget);
      }
      expect(find.byTooltip('Importar CSV'), findsOneWidget);
      expect(
        tester.getSemantics(find.text('Inicio')),
        containsSemantics(isSelected: true, isButton: true),
      );
      semantics.dispose();
    });

    for (final (name, theme, colors) in [
      ('dark', quoinDarkTheme, QuoinColors.dark),
      ('light', quoinLightTheme, QuoinColors.light),
    ]) {
      testWidgets('is opaque in the glass tint colour in $name', (
        tester,
      ) async {
        await tester.pumpWidget(_bar(style: QuoinBarStyle.plain, theme: theme));
        final fill = tester
            .widgetList<DecoratedBox>(
              find.descendant(
                of: find.byType(QuoinBarSurface),
                matching: find.byType(DecoratedBox),
              ),
            )
            .map((b) => (b.decoration as ShapeDecoration).color)
            .first;
        final tint = name == 'dark' ? colors.border : colors.surface;
        expect(fill, tint, reason: 'opaque, in the glass tint colour');
      });
    }

    testWidgets('selecting a tab still works', (tester) async {
      await tester.pumpWidget(_bar(style: QuoinBarStyle.plain));
      await tester.tap(find.text('Ajustes'));
      await tester.pumpAndSettle();
      expect(
        _pillX(tester),
        moreOrLessEquals(
          tester.getCenter(find.text('Ajustes')).dx,
          epsilon: 0.5,
        ),
      );
    });
  });
}
