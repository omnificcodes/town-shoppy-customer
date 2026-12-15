import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/application/auth_controller.dart';
import '../../features/auth/application/auth_state.dart';

/// Nobody is signed in and the person is simply browsing.
///
/// False while a stored session is still being restored, so a signed-in
/// customer never sees guest content flash past on a cold start.
final isGuestProvider = Provider<bool>((ref) {
  return switch (ref.watch(authControllerProvider)) {
    AuthUnauthenticated() || AuthSessionExpired() => true,
    AuthInitial() || AuthAuthenticated() => false,
  };
});

/// The tabs of the customer shell. They are roots, so they are opened with
/// `go`, never pushed on top of another page.
const _tabPaths = {'/home', '/offers', '/coupons', '/profile'};

/// Screens that open without signing in: everything that only shows public
/// information (shops, offers, products, associations, lucky draws), plus
/// the Coupons and Profile tabs, which show a guest version of themselves.
///
/// An allow-list on purpose: a new screen asks for sign-in until someone
/// decides it is public.
const _guestPaths = {..._tabPaths, '/merchants', '/shopping', '/lucky-draw'};

final _guestDetailPath = RegExp(r'^/(merchants|associations|products|lucky-draw)/\d+$|^/lucky-draw/\d+/watch$');

bool isGuestRoute(String location) => _guestPaths.contains(location) || _guestDetailPath.hasMatch(location);

/// The sign-in page, remembering where to carry on afterwards.
String signInLocation(String returnTo) => Uri(path: '/login', queryParameters: {'from': returnTo}).toString();

/// [from] as a page inside this app, or null when it is not one. It can come
/// from a typed or shared web address, so it is never trusted as is.
String? safeReturnPath(String? from) {
  if (from == null || !from.startsWith('/') || from.startsWith('//')) return null;
  final path = Uri.tryParse(from)?.path;
  const authPaths = {'/splash', '/login', '/register', '/impersonate', '/forgot-password', '/reset-password'};
  return path == null || authPaths.contains(path) ? null : from;
}

/// The route `extra` of the page a guest was stopped at. The address alone
/// carries no `extra`, and "Pay bill with coins" needs to know which shop.
class SignInReturnExtra {
  String? _location;
  Object? _extra;

  void remember(String location, Object? extra) {
    _location = location;
    _extra = extra;
  }

  Object? take(String location) {
    final extra = _location == location ? _extra : null;
    _location = null;
    _extra = null;
    return extra;
  }
}

final signInReturnExtraProvider = Provider<SignInReturnExtra>((ref) => SignInReturnExtra());

/// Asks a guest to sign in before an action that needs an account (saving a
/// shop, asking for coupons). Returns whether the action may go ahead, so it
/// carries on by itself once they are in.
Future<bool> ensureSignedIn(BuildContext context, WidgetRef ref) async {
  if (!ref.read(isGuestProvider)) return true;
  await context.push('/login');
  return context.mounted && !ref.read(isGuestProvider);
}

/// Called by the sign-in and sign-up screens once the person is signed in.
///
/// Only acts when they were opened ON TOP of another page: it closes them
/// and opens [returnTo], or simply reveals the page underneath. When the
/// sign-in page is the only page, the router's own redirect moves on.
void leaveSignIn(BuildContext context, WidgetRef ref, String? returnTo) {
  final router = GoRouter.of(context);
  bool onAuthPage() => const {'/login', '/register'}.contains(router.state.matchedLocation);
  if (!onAuthPage() || !router.canPop()) return;

  while (onAuthPage() && router.canPop()) {
    router.pop();
  }

  if (returnTo == null) return;
  final extra = ref.read(signInReturnExtraProvider).take(returnTo);
  // A bill cannot be opened without its shop (lost only by a web reload
  // half-way): stay on the page they came from.
  if (returnTo == '/purchases/request' && extra == null) return;

  if (_tabPaths.contains(returnTo) || returnTo.startsWith('/register-merchant')) {
    router.go(returnTo);
  } else {
    router.push(returnTo, extra: extra);
  }
}
