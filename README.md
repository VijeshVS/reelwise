# Reelwise — video recommendations powered by Catalyst

Reelwise demonstrates gradual feature releases with
[Catalyst](https://catalyst-service.vercel.app). Change the viewer ID or plan
to see which titles appear and why. The decision ledger shows each flag's
value, reason, rule ID and applicable rollout bucket.

## Live deployment

| Piece | Where |
|---|---|
| Frontend (Vercel) | https://reelwise-demo.vercel.app |
| Backend API (Render) | https://reelwise-api.onrender.com |
| Catalyst dashboard | https://catalyst-service.vercel.app |

The backend runs on Render's free tier and sleeps when idle. The frontend
therefore boots behind a loading gate: it polls the API's `/healthz` until
the backend answers (the first wake can take 1–2 minutes) and only then
reveals the app. See `waitForBackend()` in `frontend/app.js`.

## What the flags control

The provisioning script configures these flags in the `dev` environment of the
`Video Recommendations` project.

| Flag | Kind | Dev configuration | What changes in the app |
|---|---|---|---|
| `recommendation-engine` | master switch | On, enabled to all users | Off serves the global trending rail instead of personalized ranking |
| `premium-shelf` | targeting rule | Rule: `plan in [premium, family]` → true | Shows the early-access shelf for Premium and Family plans |
| `autoplay-previews` | percentage rollout | 50%, no rules | Previews start automatically for viewers in buckets 0–49 |

With the engine on, Reelwise uses the viewer ID to seed a simulated match score
for each title and shows the eight highest matches. With the engine off, everyone
sees the same eight most popular titles. The shelf and autoplay decisions work
independently in both modes.

## Architecture

Split deployment — this repo was extracted from the Catalyst monorepo's
`app-examples/video-recommendations/` example into two independently deployed
pieces that currently also run as one process locally:

```text
reelwise/
├── backend/                 # FastAPI API (Render)
│   ├── app.py               # routes, one SDK client, CORS, /healthz
│   ├── catalog.py           # 22 fictional titles and available plans
│   ├── recommender.py       # simulated matches, trending and early access
│   ├── requirements.txt     # sdk-catalyst (PyPI) + fastapi + uvicorn
│   └── .env.example
├── frontend/                # static site (Vercel)
│   ├── index.html           # UI + boot-gate overlay
│   ├── styles.css           # ivory / ink / antique-gold theme
│   ├── app.js               # boot gate (health polling), rail + ledger UI
│   ├── config.js            # window.REELWISE_API_BASE (Render origin)
│   └── vercel.json
├── scripts/
│   └── provision_demo.py    # idempotent Catalyst project/flag/key setup
├── test_recommendations.py  # API and SDK integration tests
├── render.yaml              # Render blueprint for backend/
└── Makefile
```

Request flow:

1. The browser polls `GET /healthz` until the backend is awake (boot gate),
   then calls `GET /api/recommendations` with the simulated viewer.
2. `app.py` calls `client.refresh()` once. The SDK sends `If-None-Match`; an
   unchanged environment answers `304` and no snapshot body is transferred.
3. The SDK evaluates all three flags locally (`refresh_on_evaluate=False`),
   so three decisions cost one HTTP request.
4. `recommender.py` selects personalized picks or global trending.

The SDK fails closed: if Catalyst is unreachable, every flag is false, the
API reports `snapshot.degraded`, and the UI shows the fallback banner.

Run `make test` to check all three flags against a mocked Catalyst snapshot.

## Run locally

```bash
cp backend/.env.example backend/.env   # fill in CATALYST_SDK_KEY / PROJECT_ID
make dev        # http://localhost:8002 (API + frontend, one process)
```

Or the split way: `make dev-api` plus any static server for `frontend/`
(point `frontend/config.js` at `http://localhost:8002`).

Provision the demo resources (account, project, flags, rules, SDK key) with
`make provision` (`REELWISE_PASSWORD` must be set in the environment).

## API

| Method | Path | Purpose |
|---|---|---|
| `GET` | `/healthz` | Liveness for Render + the frontend boot gate |
| `GET` | `/api/recommendations` | `user_id`, `plan` → rail, shelf, ledger |
| `GET` | `/api/health` | SDK readiness, snapshot version, flag keys |
| `GET` | `/docs` | FastAPI OpenAPI UI |

## Deploying

- **Backend (Render):** `render.yaml` is a blueprint (`rootDir: backend`,
  health check `/healthz`). Set `CATALYST_SDK_KEY` and `CATALYST_PROJECT_ID`
  as service env vars. `CORS_ORIGINS` defaults to `*`.
- **Frontend (Vercel):** static deploy of `frontend/` (`vercel deploy
  --prod`). Set `window.REELWISE_API_BASE` in `frontend/config.js` to the
  Render origin **before** deploying, so the site calls the API cross-origin.
  `reelwise.vercel.app` belongs to an unrelated project, so the production
  domain is `reelwise-gamma.vercel.app` and `reelwise-demo.vercel.app` is an
  alias that follows production deployments. The Vercel project's Root
  Directory must be `frontend` — with the repo root (`'.'`) a git-push
  deployment builds nothing and every URL answers `404 NOT_FOUND`.
