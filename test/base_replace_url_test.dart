import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:flutter_test/flutter_test.dart';

/// A shell's tab shows in the URL. Once the page holding that shell leaves the
/// root stack (its base is replaced, or it is popped), the URL must stop
/// showing the old tab.
Widget _btn(String label, VoidCallback onPressed) =>
    TextButton(onPressed: onPressed, child: Text(label));

final outletKey = GlobalKey<RouterOutletState>();

final module = createModule(
  register: (c) {
    c
      ..route(
        '/',
        child: (ctx, s) => Scaffold(
          body: Column(
            children: [
              _btn('navigateShell', () => ctx.navigate('/shell')),
              _btn('pushShell', () => ctx.pushNamed('/shell')),
            ],
          ),
        ),
      )
      ..route('/login', child: (ctx, s) => const Text('login'))
      ..route(
        '/shell',
        child: (ctx, s) => Scaffold(body: RouterOutlet(key: outletKey)),
        children: (sub) {
          sub
            ..route('/', child: (ctx, s) => const Text('tabA'))
            ..route(
              '/b',
              child: (ctx, s) => Column(
                children: [
                  _btn('replace', () => ctx.replace('/login')),
                  _btn('popAndPushNamed', () => ctx.popAndPushNamed('/login')),
                  _btn(
                    'pushNamedAndRemoveUntil',
                    () => ctx.pushNamedAndRemoveUntil('/login', (_) => false),
                  ),
                  _btn('pop', () => ctx.pop()),
                ],
              ),
            );
        },
      );
  },
);

String? _url(WidgetTester tester) {
  final router =
      tester.widget(find.byWidgetPredicate((w) => w is Router)) as Router;
  return (router.routerDelegate.currentConfiguration as RouteState?)?.uri.path;
}

/// Opens the shell with [open] and switches it to tab `/shell/b`.
Future<void> _toTabB(WidgetTester tester, String open) async {
  final boot = bootstrapModule(module);
  await tester.pumpWidget(
    MaterialApp.router(
      routerConfig: modularRouterConfig(
        boot.routes,
        injector: boot.injector,
        manager: boot.manager,
      ),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text(open));
  await tester.pumpAndSettle();
  outletKey.currentState!.navigate('/shell/b');
  await tester.pumpAndSettle();
  expect(_url(tester), '/shell/b');
}

void main() {
  for (final verb in [
    'replace',
    'popAndPushNamed',
    'pushNamedAndRemoveUntil',
  ]) {
    testWidgets(
      '$verb of the root base from a tab drops the tab from the URL',
      (tester) async {
        await _toTabB(tester, 'navigateShell');

        await tester.tap(find.text(verb));
        await tester.pumpAndSettle();

        expect(find.text('login'), findsOneWidget);
        expect(_url(tester), '/login');
      },
    );
  }

  testWidgets('popping a pushed shell drops its tab from the URL', (
    tester,
  ) async {
    await _toTabB(tester, 'pushShell');

    await tester.tap(find.text('pop'));
    await tester.pumpAndSettle();

    expect(find.text('pushShell'), findsOneWidget);
    expect(_url(tester), '/');
  });
}
