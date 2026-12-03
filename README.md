# self-hosted-runner

A GitHub Actions runner in a container, for the CamCraft gates.

## One runner

1. `cp .env.example .env`, set `NAME`, `REG_TOKEN` and `LABELS`.
2. `docker build -t github-runner:latest .`
3. Register only (takes no job yet):
   `docker compose run --rm --no-deps --entrypoint /register.sh runner`
4. Clear `REG_TOKEN` in `.env`. The registration is kept in the `runner-data` volume.
5. Start: `docker compose up -d`. Stop: `docker compose down`.

## Several runners on one host

Use one folder (one compose project) for each runner, each with its own `.env` (`NAME`).
All of them share the `runner-sccache` volume, so a warm cache helps each runner.
Split the CPUs: the sum of the `cpus` limits (and of `CAMCRAFT_GATE_JOBS`) stays at or below the core count.
Set `RUNNER_CPUS` and `RUNNER_MEMORY` in each `.env` (defaults 8 and 16G).

A registration token is valid for about one hour and can register several runners.

## Settings in .env

| Setting | Default | Meaning |
|---|---|---|
| `LABELS` | all three camcraft labels | the job kinds this runner takes |
| `COMPOSE_FILE` | `docker-compose.yml:docker-compose.docker-sock.yml` | with the Docker socket for the jobs; `docker-compose.yml` alone runs without it |
| `RUNNER_CPUS`, `RUNNER_MEMORY` | `8`, `16G` | container limits |
| `CAMCRAFT_GATE_JOBS` | `8` | gate job budget; keep it equal to `RUNNER_CPUS` |
| `RUSTC_WRAPPER`, `SCCACHE_*` | sccache on | shared compile cache |
