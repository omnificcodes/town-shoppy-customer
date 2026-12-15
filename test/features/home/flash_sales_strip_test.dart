import 'package:customer/core/routing/app_router.dart';
import 'package:customer/core/storage/secure_storage_service.dart';
import 'package:customer/core/theme/app_theme.dart';
import 'package:customer/features/auth/application/auth_controller.dart';
import 'package:customer/features/auth/application/auth_state.dart';
import 'package:customer/features/auth/data/models/account.dart';
import 'package:customer/features/home/presentation/widgets/flash_sales_strip.dart';
import 'package:customer/features/offers/data/models/offer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeStorage implements SecureStorageService {
  @override
  Future<void> write(String key, String value) async {}

  @override
  Future<String?> read(String key) async => null;

  @override
  Future<void> delete(String key) async {}
}

class _SignedIn extends AuthController {
  @override
  AuthState build() => AuthAuthenticated(
    Account.fromJson({
      'id': 1,
      'mobile_number': '+919812345600',
      'status': 'active',
      'is_super_admin': false,
      'roles': ['customer'],
      'customer_profile': {'id': 1, 'name': 'Asha', 'referral_code': 'NEW00001', 'status': 'active'},
    }),
  );
}

Offer _flashSale({required bool claimable}) => Offer.fromJson({
  'id': 12,
  'merchant': {'id': 5, 'name': 'Kairaly Bakers'},
  'title': 'Half price cakes',
  'offer_type': 'percentage',
  'is_coin_redeemable': claimable,
  'is_flash_sale': true,
});

/// The card used to open `/offers/12`, a page that does not exist. Driven
/// through the app's real router, so a dead address fails here.
void main() {
  for (final (claimable, opens) in const [(false, '/merchants/5'), (true, '/offers/12/redeem')]) {
    testWidgets('tapping a ${claimable ? 'claimable' : 'plain'} flash sale opens $opens', (tester) async {
      tester.view.physicalSize = const Size(420, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final container = ProviderContainer(
        overrides: [
          authControllerProvider.overrideWith(_SignedIn.new),
          secureStorageServiceProvider.overrideWithValue(_FakeStorage()),
          flashSalesProvider.overrideWith((ref) async => [_flashSale(claimable: claimable)]),
        ],
      );
      addTearDown(container.dispose);
      final router = container.read(appRouterProvider);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      await tester.tap(find.text('Half price cakes'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(router.state.error, isNull);
      expect(router.state.uri.toString(), opens);

      // Let the screens' failing requests and timers run out.
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(minutes: 2));
    });
  }
}
