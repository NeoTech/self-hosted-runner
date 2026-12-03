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
Give each runner enough memory: a CamCraft batch gate peaked at about 36 GB.

A registration token is valid for about one hour and can register several runners.

## Labels

Use the label of the one job kind that this runner takes. Only the cut runner has `camcraft-cut`.

## Docker socket (opt-in)

By default the jobs get no Docker socket. A job that can use the socket has root on the host,
and the post-merge gate runs merged code. To give jobs Docker on a trusted runner:

    docker compose -f docker-compose.yml -f docker-compose.docker-sock.yml up -d
