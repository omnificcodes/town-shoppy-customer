import 'package:customer/core/app_mode/app_mode_controller.dart';
import 'package:customer/core/routing/app_router.dart';
import 'package:customer/core/routing/guest_access.dart';
import 'package:customer/core/storage/secure_storage_service.dart';
import 'package:customer/core/theme/app_theme.dart';
import 'package:customer/features/auth/application/auth_controller.dart';
import 'package:customer/features/auth/application/auth_state.dart';
import 'package:customer/features/auth/data/models/account.dart';
import 'package:customer/features/purchases/data/models/purchase_request_target.dart';
import 'package:customer/features/purchases/presentation/request_purchase_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

class _FakeStorage implements SecureStorageService {
  final Map<String, String> store = {};

  @override
  Future<void> write(String key, String value) async => store[key] = value;

  @override
  Future<String?> read(String key) async => store[key];

  @override
  Future<void> delete(String key) async => store.remove(key);
}

Account _account({bool merchant = false}) => Account.fromJson({
  'id': 1,
  'mobile_number': '+919812345600',
  'status': 'active',
  'is_super_admin': false,
  'roles': ['customer'],
  'customer_profile': {'id': 1, 'name': 'Asha', 'referral_code': 'NEW00001', 'status': 'active'},
  if (merchant)
    'merchant_owner_profiles': [
      {'id': 1, 'merchant_id': 5, 'status': 'active'},
    ],
});

/// Flipped between states by the test, the way a real sign-in would.
class _ScriptedAuth extends AuthController {
  _ScriptedAuth([this._initial = const AuthUnauthenticated()]);

  final AuthState _initial;

  @override
  AuthState build() => _initial;

  void signIn({bool merchant = false}) => state = AuthAuthenticated(_account(merchant: merchant));
  void signedOut() => state = const AuthUnauthenticated();
  void expire() => state = const AuthSessionExpired();

  @override
  Future<void> retryRestore() async {}
}

void main() {
  late _ScriptedAuth auth;
  late GoRouter router;

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 400));
    }
  }

  Future<void> open(WidgetTester tester, {AuthState initial = const AuthUnauthenticated()}) async {
    tester.view.physicalSize = const Size(420, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    auth = _ScriptedAuth(initial);
    final container = ProviderContainer(
      overrides: [
        authControllerProvider.overrideWith(() => auth),
        secureStorageServiceProvider.overrideWithValue(_FakeStorage()),
      ],
    );
    addTearDown(container.dispose);
    container.read(appModeControllerProvider);
    router = container.read(appRouterProvider);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
      ),
    );
    await settle(tester);
  }

  /// The screens fire real (failing) requests here; let their retry timers
  /// run out before the tree goes.
  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 2));
  }

  String here() => router.state.uri.toString();

  testWidgets('the app opens on Home without an account, with both ways in', (tester) async {
    await open(tester);

    expect(here(), '/home');
    expect(find.text('Free Sign Up & Start Saving'), findsOneWidget);
    expect(find.text('Sign in'), findsOneWidget);
    await close(tester);
  });

  for (final path in const [
    '/offers',
    '/coupons',
    '/profile',
    '/merchants',
    '/merchants/5',
    '/associations/2',
    '/shopping',
    '/products/7',
    '/lucky-draw',
    '/lucky-draw/3',
  ]) {
    testWidgets('a guest can open $path', (tester) async {
      await open(tester);
      router.go(path);
      await settle(tester);

      expect(here(), path);
      await close(tester);
    });
  }

  for (final path in const [
    '/wallet',
    '/notifications',
    '/purchases',
    '/purchases/scan',
    '/purchases/my-qr',
    '/favorites',
    '/redeem',
    '/referrals',
    '/offers/4/redeem',
    '/coupons/9',
    '/lucky-draw/my-wins',
    '/profile/edit',
    '/business',
  ]) {
    testWidgets('$path asks a guest to sign in', (tester) async {
      await open(tester);
      router.push(path);
      await settle(tester);

      expect(here(), signInLocation(path));
      await close(tester);
    });
  }

  testWidgets('signing in opens the page that asked for it, with Home still behind it', (tester) async {
    await open(tester);
    router.push('/wallet');
    await settle(tester);

    auth.signIn();
    await settle(tester);
    expect(here(), '/wallet');

    router.pop();
    await settle(tester);
    expect(here(), '/home');
    await close(tester);
  });

  testWidgets('signing up from the login page also opens the page that asked', (tester) async {
    await open(tester);
    router.push('/wallet');
    await settle(tester);
    await tester.tap(find.text('Free Sign Up & Start Saving'));
    await settle(tester);
    expect(router.state.matchedLocation, '/register');

    auth.signIn();
    await settle(tester);
    expect(here(), '/wallet');
    router.pop();
    await settle(tester);
    expect(here(), '/home');
    await close(tester);
  });

  testWidgets('"Pay bill with coins" still knows the shop after signing in', (tester) async {
    await open(tester);
    router.push('/merchants/5');
    await settle(tester);
    router.push('/purchases/request', extra: PurchaseRequestTarget.merchantId(5));
    await settle(tester);
    expect(router.state.matchedLocation, '/login');

    auth.signIn();
    await settle(tester);
    expect(here(), '/purchases/request');
    final target = tester.widget<RequestPurchaseScreen>(find.byType(RequestPurchaseScreen)).target;
    expect((target as MerchantPurchaseTarget).merchantId, 5);
    await close(tester);
  });

  testWidgets('choosing to sign in from a shop returns to that shop', (tester) async {
    await open(tester);
    router.push('/merchants/5');
    await settle(tester);
    router.push('/login');
    await settle(tester);

    auth.signIn();
    await settle(tester);
    expect(here(), '/merchants/5');
    await close(tester);
  });

  testWidgets('the login page can be closed to go on browsing', (tester) async {
    await open(tester);
    router.push('/wallet');
    await settle(tester);
    await tester.tap(find.byTooltip('Back'));
    await settle(tester);

    expect(here(), '/home');
    await close(tester);
  });

  testWidgets('a protected address opened directly returns there after sign-in', (tester) async {
    await open(tester);
    router.go('/purchases');
    await settle(tester);
    expect(here(), signInLocation('/purchases'));

    auth.signIn();
    await settle(tester);
    expect(here(), '/purchases');
    await close(tester);
  });

  testWidgets('a business owner still gets the app chooser after signing in', (tester) async {
    await open(tester);
    router.push('/login');
    await settle(tester);
    auth.signIn(merchant: true);
    await settle(tester);

    expect(here(), '/choose-mode');
    await close(tester);
  });

  testWidgets('signing out lands on Home as a guest', (tester) async {
    await open(tester, initial: AuthAuthenticated(_account()));
    router.go('/profile');
    await settle(tester);
    router.push('/wallet');
    await settle(tester);

    auth.signedOut();
    await settle(tester);
    expect(here(), '/home');
    expect(find.text('Free Sign Up & Start Saving'), findsOneWidget);
    await close(tester);
  });

  testWidgets('an expired session says so on the login page, and can be dismissed', (tester) async {
    await open(tester, initial: AuthAuthenticated(_account()));
    auth.expire();
    await settle(tester);
    expect(router.state.matchedLocation, '/login');
    expect(find.text('Your session expired. Please sign in again.'), findsOneWidget);

    await tester.tap(find.byTooltip('Back'));
    await settle(tester);
    expect(here(), '/home');
    await close(tester);
  });

  test('only a page inside the app is accepted as a return address', () {
    expect(safeReturnPath('/wallet'), '/wallet');
    expect(safeReturnPath('/merchants?x=1'), '/merchants?x=1');
    expect(safeReturnPath(null), isNull);
    expect(safeReturnPath('https://evil.example'), isNull);
    expect(safeReturnPath('//evil.example'), isNull);
    expect(safeReturnPath('/login?from=/wallet'), isNull);
  });
}
