import aasa from "./apple-app-site-association.json";

// Serves https://masto.nyc/.well-known/apple-app-site-association so iOS will open masto.nyc
// links in Masto NYC (universal links).
//
// The route in wrangler.toml is scoped to that exact path, deliberately: Mastodon serves several
// other /.well-known/ endpoints (webfinger, nodeinfo, host-meta) that must keep reaching the
// origin untouched. Never widen the route to /.well-known/*.
//
// Apple fetches this through its own CDN, and is strict: 200, application/json, HTTPS, no
// redirect. Serving it from a Worker means it does not depend on the origin and needs no access
// to the Mastodon host. It is a separate Worker from the Android fork's assetlinks.json one, so
// deploying either repository can never take the other's file down.
export default {
	fetch(request) {
		if (request.method !== "GET" && request.method !== "HEAD") {
			return new Response("Method Not Allowed", {
				status: 405,
				headers: { allow: "GET, HEAD" },
			});
		}
		return new Response(JSON.stringify(aasa, null, 2) + "\n", {
			headers: {
				"content-type": "application/json",
				"cache-control": "public, max-age=300",
			},
		});
	},
};
