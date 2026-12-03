FROM ubuntu:24.04

ARG RUNNER_VERSION="2.338.2"
ARG SCCACHE_VERSION="0.19.0"
ARG DEBIAN_FRONTEND=noninteractive

ENV RUSTUP_HOME=/usr/local/rustup \
    CARGO_HOME=/usr/local/cargo \
    PATH=/usr/local/cargo/bin:$PATH \
    RUSTUP_TERM_COLOR=never \
    RUSTUP_TERM_PROGRESS_WHEN=never \
    CARGO_TERM_PROGRESS_WHEN=never \
    CARGO_TERM_COLOR=never \
    VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json \
    VK_DRIVER_FILES=/usr/share/vulkan/icd.d/lvp_icd.json \
    LIBGL_ALWAYS_SOFTWARE=1

# Update and upgrade the system
RUN apt update -y && apt upgrade -y && rm -rf /var/lib/apt/lists/*

# Add a user named docker
RUN useradd -m docker

# Install necessary packages, GitHub CLI, and Docker CLI.
# pkg-config, libwayland-dev, libxkbcommon-dev, libx11-dev and libudev-dev are the Linux build packages
# that CamCraft needs (its `runners` skill); clang and mold are the linker tools; the Mesa packages and
# xvfb run the UI test suites without a display.
RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates curl gnupg \
    && install -m 0755 -d /etc/apt/keyrings \
    && curl -fsSL https://cli.github.com/packages/githubcli-archive-keyring.gpg -o /etc/apt/keyrings/githubcli-archive-keyring.gpg \
    && chmod go+r /etc/apt/keyrings/githubcli-archive-keyring.gpg \
    && echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main" > /etc/apt/sources.list.d/github-cli.list \
    && curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc \
    && chmod a+r /etc/apt/keyrings/docker.asc \
    && echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu $(. /etc/os-release && echo "${VERSION_CODENAME}") stable" > /etc/apt/sources.list.d/docker.list \
    && apt-get update && apt-get install -y --no-install-recommends \
    build-essential docker-buildx-plugin docker-ce-cli docker-compose-plugin gh git jq libffi-dev libssl-dev \
    python3 python3-dev python3-pip python3-venv ssh sudo xvfb mesa-vulkan-drivers libgl1-mesa-dri libvulkan1 \
    pkg-config libwayland-dev libxkbcommon-dev libxkbcommon-x11-0 libx11-dev libudev-dev clang mold cmake \
    && curl https://sh.rustup.rs -sSf | sh -s -- --default-toolchain stable -y --no-modify-path --profile minimal --component clippy \
    && rustup --version \
    && cargo --version \
    && rm -rf /var/lib/apt/lists/*

# sccache: one compile cache for all runner containers (a named volume in docker-compose.yml).
# Without it each gate is a cold build, because actions/checkout cleans target/.
RUN curl -LfsS -o sccache.tar.gz https://github.com/mozilla/sccache/releases/download/v${SCCACHE_VERSION}/sccache-v${SCCACHE_VERSION}-x86_64-unknown-linux-musl.tar.gz \
    && curl -LfsS -o sccache.tar.gz.sha256 https://github.com/mozilla/sccache/releases/download/v${SCCACHE_VERSION}/sccache-v${SCCACHE_VERSION}-x86_64-unknown-linux-musl.tar.gz.sha256 \
    && echo "$(cat sccache.tar.gz.sha256)  sccache.tar.gz" | sha256sum -c - \
    && tar -xzf sccache.tar.gz --strip-components=1 -C /usr/local/bin sccache-v${SCCACHE_VERSION}-x86_64-unknown-linux-musl/sccache \
    && chmod 755 /usr/local/bin/sccache \
    && rm sccache.tar.gz sccache.tar.gz.sha256 \
    && sccache --version

RUN curl -LfsS -o zola.tar.gz https://github.com/getzola/zola/releases/download/v0.23.6/zola-v0.23.6-x86_64-unknown-linux-musl.tar.gz \
    && tar -xzf zola.tar.gz -C /usr/local/bin zola \
    && chmod 755 /usr/local/bin/zola \
    && curl -LfsS -o node.tar.xz https://nodejs.org/dist/v22.23.5/node-v22.23.5-linux-x64.tar.xz \
    && mkdir -p /usr/local/lib/nodejs \
    && tar -xJf node.tar.xz -C /usr/local/lib/nodejs \
    && ln -sfn /usr/local/lib/nodejs/node-v22.23.5-linux-x64/bin/node /usr/local/bin/node

# Add docker user to docker group and allow GID fix at startup.
# The GID fix is used only when the opt-in Docker socket file (docker-compose.docker-sock.yml) is used.
RUN usermod -aG docker docker \
    && echo "docker ALL=(root) NOPASSWD: /usr/sbin/groupmod" >> /etc/sudoers \
    && mkdir -p /home/docker/.cache/sccache
# Set up the actions runner
RUN cd /home/docker && mkdir actions-runner && cd actions-runner \
    && curl -o actions-runner-linux-x64-${RUNNER_VERSION}.tar.gz -L https://github.com/actions/runner/releases/download/v${RUNNER_VERSION}/actions-runner-linux-x64-${RUNNER_VERSION}.tar.gz \
    && tar xzf actions-runner-linux-x64-${RUNNER_VERSION}.tar.gz

# Change ownership to docker user and install dependencies
RUN chown -R docker /home/docker && /home/docker/actions-runner/bin/installdependencies.sh

# Copy the start and register scripts and make them executable
COPY --chmod=+x start.sh /start.sh
COPY --chmod=+x register.sh /register.sh

# Switch to docker user
USER docker

# Define the entrypoint
ENTRYPOINT ["/start.sh"]
