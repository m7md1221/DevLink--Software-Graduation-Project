{{flutter_js}}
{{flutter_build_config}}

// The renderer ships with the app (build/web/canvaskit). Without this the loader fetches it
// from www.gstatic.com first, which made the first screen wait 30 s or more on a slow link.
_flutter.loader.load({
  config: {
    canvasKitBaseUrl: "canvaskit/",
  },
});
