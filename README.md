# Coffee Touring (Turismo Cafetera) — web deploy

Static Godot web build for `https://coffeetouring.gurisitos.games`.

The site root contains the threaded Godot web export. `index.pck` is the raw
pack emitted by Godot.

## Hosting

Render static site from this repo's `main`, `staticPublishPath: .`, headers in
`render.yaml`:

- `Cross-Origin-Opener-Policy: same-origin` and
  `Cross-Origin-Embedder-Policy: require-corp` are required by the threaded
  build (SharedArrayBuffer). Without them the shell shows an isolation error.
- `no-cache` on the entry files so a new build is picked up on revalidation.
- Do not add a custom `Content-Encoding` header for `/index.pck`.
- The custom domain is declared in `render.yaml`; DNS is a DNS-only CNAME for
  `coffeetouring` to the service's `*.onrender.com` hostname, no AAAA.

## Publish

Run from this deploy checkout with a clean game checkout, its pinned Godot
version and export templates, and push access to `origin`:

    ./publish.sh /path/to/coffee-touring

The script exports `Web (threads)` and publishes a single root commit to
`origin/main` with a force-with-lease. `SHA256SUMS` verifies the files as stored
in the deploy repo. The script leaves the deploy checkout unchanged.

The script triggers a Render deploy when `RENDER_API_KEY` is set. Otherwise,
select **Manual Deploy → Deploy latest commit** in Render after the push.
This service uses a public Git URL, so pushes do not trigger a deploy.
Check that the served PCK's decoded SHA-256 matches its `SHA256SUMS` entry:

    curl -fsS --compressed https://coffeetouring.gurisitos.games/index.pck | sha256sum
