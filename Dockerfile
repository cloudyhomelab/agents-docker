# Copyright (c) 2026 binarycodes
# GNU General Public License v3.0+ (see LICENSE or https://www.gnu.org/licenses/gpl-3.0.txt)
# SPDX-License-Identifier: GPL-3.0-or-later

# The toolchains are the published base, built from base/; docker-bake.hcl
# assembles the reference from its pinned tag and digest. Declared here because
# a FROM can only read an arg from above the first stage.
ARG BASE_IMAGE

# Declarations only -- every stage redeclares what it uses. They are here
# because one bake target passes every agent version to every agent build,
# which reaches just one of the CLI stages, and an arg no reached stage declares
# is one BuildKit warns about.
ARG CLAUDE_VERSION
ARG CODEX_VERSION
ARG GEMINI_VERSION
ARG OPENCODE_VERSION


#====================
# runtime
#====================
FROM ${BASE_IMAGE} AS runtime

COPY --chmod=0755 scripts/agent-entrypoint /usr/local/bin/agent-entrypoint
ENTRYPOINT ["/usr/local/bin/agent-entrypoint"]


#====================
# claude
#====================
FROM runtime AS claude
ARG CLAUDE_VERSION

RUN --mount=type=cache,target=/root/.npm,sharing=locked \
    npm install -g --prefix /usr/local @anthropic-ai/claude-code@"${CLAUDE_VERSION}" \
    && install -d -o agent -g agent /home/agent/.claude

# The pin in docker-bake.hcl is the only way the version should change.
ENV DISABLE_AUTOUPDATER=1
# Moves .claude.json, which holds theme, onboarding and folder trust, into the config volume
ENV CLAUDE_CONFIG_DIR=/home/agent/.claude

USER 1000
WORKDIR /home/agent
CMD ["claude"]


#====================
# codex
#====================
FROM runtime AS codex
ARG CODEX_VERSION

RUN --mount=type=cache,target=/root/.npm,sharing=locked \
    npm install -g --prefix /usr/local @openai/codex@"${CODEX_VERSION}" \
    && install -d -o agent -g agent /home/agent/.codex

USER 1000
WORKDIR /home/agent
CMD ["codex"]


#====================
# gemini
#====================
FROM runtime AS gemini
ARG GEMINI_VERSION

RUN --mount=type=cache,target=/root/.npm,sharing=locked \
    npm install -g --prefix /usr/local @google/gemini-cli@"${GEMINI_VERSION}" \
    && install -d -o agent -g agent /home/agent/.gemini

USER 1000
WORKDIR /home/agent
CMD ["gemini"]


#====================
# opencode
#====================
FROM runtime AS opencode
ARG OPENCODE_VERSION

# The parents are listed so that they, too, belong to agent: a volume mounted on
# a missing path gets root-owned directories above it.
# The postinstall picks the x64 binary by the build host's CPU (AVX2 or
# baseline), so the image carries whichever the builder supports.
RUN --mount=type=cache,target=/root/.npm,sharing=locked \
    npm install -g --prefix /usr/local @opencode/cli@"${OPENCODE_VERSION}" \
    && install -d -o agent -g agent \
        /home/agent/.config /home/agent/.config/opencode \
        /home/agent/.local /home/agent/.local/share /home/agent/.local/share/opencode \
        /home/agent/.local/state /home/agent/.local/state/opencode

# The pin in docker-bake.hcl is the only way the version should change.
ENV OPENCODE_DISABLE_AUTOUPDATE=1

USER 1000
WORKDIR /home/agent
CMD ["opencode"]
