# backend/

Put the backend API here (replace this file). The platform expects:

- A Node.js app with `package.json` and a `start` script (a `build` script runs first if present).
- It listens on `process.env.PORT` (3000).
- `GET /api/health` returns 200 without touching the database. The ALB uses it for health checks.
- All routes live under `/api`, because the ALB sends only `/api` and `/api/*` to the backend.
- It connects with `process.env.MONGODB_URI`. In AWS this comes from Secrets Manager and points at DocumentDB with TLS (`tlsCAFile=/etc/ssl/docdb/global-bundle.pem`, `retryWrites=false`). Locally it points at the `mongo` container.
- Optional `test` and `lint` scripts: CI runs them when they exist.

The image is built with `docker/backend.Dockerfile`. To use your own Dockerfile instead, add `backend/Dockerfile` that listens on port 3000 and keeps the CA bundle at the path above; CI picks it up automatically.
