#!/bin/bash
# Register this runner without starting it: no run.sh, so it takes no job.
# Usage (on the host, in this folder, with REG_TOKEN set in .env):
#   docker compose run --rm --no-deps --entrypoint /register.sh runner
# Later, `docker compose up -d` starts it; start.sh sees the saved registration and skips this step.

: "${REPO:?REPO env var required}"
: "${NAME:?NAME env var required}"
: "${REG_TOKEN:?REG_TOKEN env var required}"

cd /home/docker/actions-runner || exit 1

if [ -f .runner ]; then
  echo "Already registered as ${NAME}; nothing to do."
  exit 0
fi

CONFIG_ARGS=(--unattended --url "https://github.com/${REPO}" --token "${REG_TOKEN}" --name "${NAME}")
[ -n "${LABELS}" ]       && CONFIG_ARGS+=(--labels "${LABELS}")
[ -n "${RUNNER_GROUP}" ] && CONFIG_ARGS+=(--runnergroup "${RUNNER_GROUP}")
[ -n "${WORK_DIR}" ]     && CONFIG_ARGS+=(--work "${WORK_DIR}")
[ "${EPHEMERAL}" = "true" ]           && CONFIG_ARGS+=(--ephemeral)
[ "${DISABLE_AUTO_UPDATE}" = "true" ] && CONFIG_ARGS+=(--disableupdate)

./config.sh "${CONFIG_ARGS[@]}"
echo "Registered ${NAME}. It is offline until: docker compose up -d"
