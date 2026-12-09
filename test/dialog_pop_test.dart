import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:flutter_test/flutter_test.dart';

/// A dialog opened from a pushed feature page: popping from inside it must
/// close only the dialog, never the page under it (#1065).
Object? dialogResult;

final featureModule = createModule(
  path: '/feature',
  register: (c) {
    c.route(
      '/page',
      child: (ctx, s) => Scaffold(
        body: Column(
          children: [
            const Text('feature page'),
            TextButton(
              onPressed: () async {
                dialogResult = await showDialog<String>(
                  context: ctx,
                  builder: (dctx) => AlertDialog(
                    content: const Text('dialog'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(dctx, 'navigator'),
                        child: const Text('Navigator.pop'),
                      ),
                      TextButton(
                        onPressed: () => dctx.pop('pop'),
                        child: const Text('context.pop'),
                      ),
                      TextButton(
                        onPressed: () => dctx.maybePop('maybePop'),
                        child: const Text('context.maybePop'),
                      ),
                    ],
                  ),
                );
              },
              child: const Text('open'),
            ),
          ],
        ),
      ),
    );
  },
);

final appModule = createModule(
  register: (c) {
    c
      ..route(
        '/',
        child: (ctx, s) => Scaffold(
          body: TextButton(
            onPressed: () => ctx.pushNamed('/feature/page'),
            child: const Text('go'),
          ),
        ),
      )
      ..module(featureModule);
  },
);

class _Root extends StatelessWidget {
  const _Root();
  @override
  Widget build(BuildContext context) =>
      MaterialApp.router(routerConfig: ModularApp.routerConfigOf(context));
}

void main() {
  const cases = {
    'Navigator.pop': 'navigator',
    'context.pop': 'pop',
    'context.maybePop': 'maybePop',
  };

  for (final MapEntry(key: button, value: result) in cases.entries) {
    testWidgets('$button in a dialog closes only the dialog', (tester) async {
      dialogResult = null;
      await tester.pumpWidget(
        ModularApp(module: appModule, child: const _Root()),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('go'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.text('dialog'), findsOneWidget);

      await tester.tap(find.text(button));
      await tester.pumpAndSettle();

      expect(find.text('dialog'), findsNothing);
      expect(find.text('feature page'), findsOneWidget);
      expect(dialogResult, result);
    });
  }
}
