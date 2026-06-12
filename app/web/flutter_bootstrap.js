// Custom bootstrap so Safari / WebKit can load the engine reliably.
// Default loader may pick variants that fail silently (blank white page).
{{flutter_js}}
{{flutter_build_config}}

_flutter.loader.load({
  config: {
    // Full CanvasKit works across browsers; "chromium" / auto can break on Safari.
    canvasKitVariant: 'full',
    // Multi-threaded Skwasm needs SharedArrayBuffer + COOP/COEP; Safari often lacks these.
    forceSingleThreadedSkwasm: true,
  },
});
