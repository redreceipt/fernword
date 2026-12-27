// Always tries the network first, so updates arrive; falls back to the copy so it plays offline.
const files = ["./", "style.css", "app.js", "game.js", "scenery.js", "levels.json", "icon.png", "manifest.webmanifest"];

addEventListener("install", (event) => {
  event.waitUntil(caches.open("fernword").then((cache) => cache.addAll(files)));
});

addEventListener("fetch", (event) => {
  event.respondWith((async () => {
    const cache = await caches.open("fernword");
    try {
      const response = await fetch(event.request);
      if (response.ok) event.waitUntil(cache.put(event.request, response.clone()));
      return response;
    } catch {
      return (await cache.match(event.request)) ?? Response.error();
    }
  })());
});
