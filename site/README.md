# Website

`index.html` is the MovieZen-TUI landing page. It is a single self-contained
file (inline CSS and JS; Tailwind, three.js, Lucide and Google Fonts load from
their public CDNs), so it can be served as-is.

Deployment is handled by `.github/workflows/pages.yml`, which publishes one
GitHub Pages artifact:

| Path | Content |
| :--- | :--- |
| `/` | `site/index.html` |
| `/docs/` | the mdBook build of `docs/` |

GitHub Pages must be enabled once for the repository:
**Settings → Pages → Build and deployment → Source: GitHub Actions**.

The site is then published at <https://sufiyan-sabeel.github.io/MovieZen-TUI/>.
To preview locally:

```bash
python3 -m http.server 8000 --directory site
```
