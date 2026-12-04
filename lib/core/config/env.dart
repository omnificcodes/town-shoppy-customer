/// Compile-time environment configuration.
///
/// No API URL is hardcoded into app logic — every build picks its target
/// via `--dart-define`, e.g.:
///
/// ```
/// flutter run --dart-define=API_BASE_URL=https://staging.townshoppy.app/api/v1
/// ```
///
/// Defaults when a value is NOT passed:
/// - release builds (`flutter build apk/appbundle/ipa --release`) use the
///   production servers below, so a store build made without the flags
///   still reaches the real API instead of failing with "couldn't connect"
///   (this is what got a Play Store build rejected);
/// - debug/profile builds use the local Laravel Sail host (`10.0.2.2` is
///   the Android emulator's alias for the host machine's `localhost`).
/// Passing a `--dart-define` always wins over these defaults.
class Env {
  Env._();

  /// True in `--release` builds. Same definition as Flutter's `kReleaseMode`,
  /// kept here so this file has no Flutter import.
  static const bool _isReleaseBuild = bool.fromEnvironment('dart.vm.product');

  static const String _productionApiBaseUrl = 'https://api.townshoppy.com/api/v1';
  static const String _productionMerchantWebUrl = 'https://app.townshoppy.com';
  static const String _productionCustomerWebUrl = 'https://customer.townshoppy.com';

  static const String name = String.fromEnvironment(
    'APP_ENV',
    defaultValue: _isReleaseBuild ? 'production' : 'development',
  );

  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: _isReleaseBuild ? _productionApiBaseUrl : 'http://10.0.2.2:8000/api/v1',
  );

  /// Origin of the merchant web app (no trailing slash), used only for the
  /// subscription checkout handoff -- Business mode opens
  /// `<origin>/merchant/subscriptions/subscribe` in the browser rather than
  /// embedding a payment SDK (product decision: keeps the app clear of the
  /// app stores' in-app-purchase rules). Empty when not configured, in
  /// which case the Subscriptions screen explains where to subscribe
  /// instead of offering a dead link.
  static const String merchantWebUrl = String.fromEnvironment(
    'MERCHANT_WEB_URL',
    defaultValue: _isReleaseBuild ? _productionMerchantWebUrl : '',
  );

  /// This app's OWN hosted web origin (no trailing slash) -- used only to
  /// build a shareable product link (`$customerWebUrl/products/{id}`) for
  /// the WhatsApp order message, since that link must be a real URL a
  /// recipient without the app can still open in a browser. Empty when not
  /// configured (e.g. local dev), in which case the order message simply
  /// omits the link rather than sending a dead one.
  static const String customerWebUrl = String.fromEnvironment(
    'CUSTOMER_WEB_URL',
    defaultValue: _isReleaseBuild ? _productionCustomerWebUrl : '',
  );

  static bool get isProduction => name == 'production';
}
