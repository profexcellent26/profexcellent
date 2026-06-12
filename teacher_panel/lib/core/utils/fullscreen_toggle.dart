import 'fullscreen_stub.dart' if (dart.library.html) 'fullscreen_web.dart' as impl;

void requestBrowserFullscreen() => impl.requestBrowserFullscreen();

void exitBrowserFullscreen() => impl.exitBrowserFullscreen();

bool get browserFullscreenActive => impl.browserFullscreenActive;
