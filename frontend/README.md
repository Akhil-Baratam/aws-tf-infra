# frontend/

Put the frontend app here (replace this file). The platform expects:

- `package.json` with a `build` script. Output goes to `dist/` (Vite) or `build/` (Create React App).
- API calls go to the same origin under `/api` (the ALB routes `/api/*` to the backend). The build gets `VITE_API_BASE_URL=/api` and `REACT_APP_API_BASE_URL=/api`.
- Optional `test` and `lint` scripts: CI runs them when they exist.

The image is built with `docker/frontend.Dockerfile` and served by nginx on port 8080.
To use your own Dockerfile instead, add `frontend/Dockerfile` that serves on port 8080; CI picks it up automatically.
