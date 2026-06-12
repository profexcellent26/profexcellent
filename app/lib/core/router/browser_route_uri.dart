import 'browser_route_uri_stub.dart'
    if (dart.library.html) 'browser_route_uri_web.dart' as impl;

/// Prefer this over [Uri.base] when resolving the initial route on **web** so
/// hash-based URLs (`/#/prof/web`) match [GoRouter].
Uri browserUriForRouting() => impl.browserUriForRouting();
