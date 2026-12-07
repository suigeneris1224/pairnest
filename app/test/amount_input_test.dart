import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pairnest/core/theme/app_theme.dart';
import 'package:pairnest/core/theme/palettes.dart';
import 'package:pairnest/core/widgets/kit.dart';

void main() {
  testWidgets('a focused amount field draws no outline (the theme gives text fields one)', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(paletteById('sage'), brandFonts: false),
        home: Scaffold(body: AmountInput(controller: controller)),
      ),
    );
    await tester.tap(find.byType(TextField));
    await tester.pumpAndSettle();

    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.focusNode?.hasFocus ?? true, isTrue);
    final decorator = tester.widget<InputDecorator>(find.byType(InputDecorator));
    expect(decorator.isFocused, isTrue);
    expect(decorator.decoration.focusedBorder, InputBorder.none);
    expect(decorator.decoration.enabledBorder, InputBorder.none);
  });
}
