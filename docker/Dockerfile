# syntax=docker/dockerfile:1

# pre-build stage
FROM node:24-bookworm-slim AS node

# npm/pnpm are only needed while building assets and for development images;
# production only runs the node binary.
FROM node AS node-modules
ARG RAILS_ENV=production
RUN if [ "$RAILS_ENV" = "production" ]; then \
  rm -rf /usr/local/lib/node_modules/* \
  && rm -f /usr/local/bin/npm /usr/local/bin/npx /usr/local/bin/corepack; \
  fi

FROM ruby:3.4.4-slim-bookworm AS pre-builder

ARG NODE_VERSION="24.13.0"
ARG PNPM_VERSION="10.2.0"
ENV NODE_VERSION=${NODE_VERSION}
ENV PNPM_VERSION=${PNPM_VERSION}

# ARG default to production settings
# For development docker builds override ARGS
ARG BUNDLE_WITHOUT="development:test"
ENV BUNDLE_WITHOUT ${BUNDLE_WITHOUT}
ENV BUNDLER_VERSION=2.5.16

ARG RAILS_SERVE_STATIC_FILES=true
ENV RAILS_SERVE_STATIC_FILES ${RAILS_SERVE_STATIC_FILES}

ARG RAILS_ENV=production
ENV RAILS_ENV ${RAILS_ENV}

ARG NODE_OPTIONS="--max-old-space-size=4096 --openssl-legacy-provider"
ENV NODE_OPTIONS ${NODE_OPTIONS}

ENV BUNDLE_PATH="/gems"

# Install build dependencies for native gems; Debian glibc lets Bundler use
# precompiled platform gems (grpc, nokogiri, etc.) instead of compiling them.
RUN apt-get update && apt-get install -y --no-install-recommends \
  build-essential \
  ca-certificates \
  curl \
  git \
  libffi-dev \
  libpq-dev \
  libssl-dev \
  libvips42 \
  libxml2-dev \
  libxslt1-dev \
  libyaml-dev \
  postgresql-client \
  tzdata \
  zlib1g-dev \
  && rm -rf /var/lib/apt/lists/* \
  && mkdir -p /var/app \
  && gem install bundler -v "$BUNDLER_VERSION"

COPY --from=node /usr/local/bin/node /usr/local/bin/
COPY --from=node /usr/local/lib/node_modules /usr/local/lib/node_modules
RUN ln -s /usr/local/lib/node_modules/npm/bin/npm-cli.js /usr/local/bin/npm \
  && ln -s /usr/local/lib/node_modules/npm/bin/npx-cli.js /usr/local/bin/npx

RUN npm install -g pnpm@${PNPM_VERSION}

RUN echo 'export PNPM_HOME="/root/.local/share/pnpm"' >> /root/.bashrc \
  && echo 'export PATH="$PNPM_HOME:$PATH"' >> /root/.bashrc \
  && export PNPM_HOME="/root/.local/share/pnpm" \
  && export PATH="$PNPM_HOME:$PATH" \
  && pnpm --version

# Persist the environment variables in Docker
ENV PNPM_HOME="/root/.local/share/pnpm"
ENV PATH="$PNPM_HOME:$PATH"

WORKDIR /app

COPY Gemfile Gemfile.lock ./

# Use precompiled platform gems (x86_64-linux) instead of compiling gems
# like grpc from source; cache downloads so dependency changes are fast.
RUN --mount=type=cache,id=bundler-gems,target=/gems/ruby/3.4.0/cache \
  --mount=type=cache,id=bundler-index,target=/root/.bundle/cache \
  if [ "$RAILS_ENV" = "production" ]; then \
    bundle config set --local without 'development test'; \
  fi \
  && bundle install -j "$(nproc)" -r 3

COPY package.json pnpm-lock.yaml ./
RUN --mount=type=cache,id=pnpm-store,target=/pnpm/store \
  pnpm install --frozen-lockfile --prefer-offline --store-dir=/pnpm/store

COPY . /app

# creating a log directory so that image wont fail when RAILS_LOG_TO_STDOUT is false
# https://github.com/chatwoot/chatwoot/issues/701
RUN mkdir -p /app/log

# generate production assets if production environment
# JS dependencies are already installed above, so skip vite_ruby's extra `pnpm install`.
RUN --mount=type=cache,id=bootsnap,target=/app/tmp/cache/bootsnap \
  if [ "$RAILS_ENV" = "production" ]; then \
    SECRET_KEY_BASE=precompile_placeholder RAILS_LOG_TO_STDOUT=enabled VITE_RUBY_SKIP_ASSETS_PRECOMPILE_INSTALL=true \
      bundle exec rake assets:precompile \
    && rm -rf spec tests node_modules tmp/cache; \
  fi

# Store the commit SHA without needing the full .git directory in the build context
ARG GIT_SHA=unknown
RUN echo "${GIT_SHA}" > /app/.git_sha

# Remove unnecessary files
RUN rm -rf /gems/ruby/3.4.0/cache/*.gem \
  && find /gems/ruby/3.4.0/gems/ \( -name "*.c" -o -name "*.o" \) -delete \
  && rm -rf .git \
  && rm .gitignore

# final build stage
FROM ruby:3.4.4-slim-bookworm

ARG NODE_VERSION="24.13.0"
ARG PNPM_VERSION="10.2.0"
ENV NODE_VERSION=${NODE_VERSION}
ENV PNPM_VERSION=${PNPM_VERSION}

ARG BUNDLE_WITHOUT="development:test"
ENV BUNDLE_WITHOUT ${BUNDLE_WITHOUT}
ENV BUNDLER_VERSION=2.5.16

ARG EXECJS_RUNTIME="Disabled"
ENV EXECJS_RUNTIME ${EXECJS_RUNTIME}

ARG RAILS_SERVE_STATIC_FILES=true
ENV RAILS_SERVE_STATIC_FILES ${RAILS_SERVE_STATIC_FILES}

ARG RAILS_ENV=production
ENV RAILS_ENV ${RAILS_ENV}
ENV BUNDLE_PATH="/gems"

RUN apt-get update && apt-get install -y --no-install-recommends \
  build-essential \
  ca-certificates \
  git \
  imagemagick \
  libpq-dev \
  libvips42 \
  openssl \
  postgresql-client \
  tzdata \
  && rm -rf /var/lib/apt/lists/* \
  && gem install bundler -v "$BUNDLER_VERSION"

COPY --from=node-modules /usr/local/bin/node /usr/local/bin/
COPY --from=node-modules /usr/local/lib/node_modules /usr/local/lib/node_modules

RUN if [ "$RAILS_ENV" != "production" ]; then \
  apt-get update \
  && apt-get install -y --no-install-recommends curl \
  && rm -rf /var/lib/apt/lists/* \
  && ln -s /usr/local/lib/node_modules/npm/bin/npm-cli.js /usr/local/bin/npm \
  && ln -s /usr/local/lib/node_modules/npm/bin/npx-cli.js /usr/local/bin/npx \
  && npm install -g pnpm@${PNPM_VERSION} \
  && pnpm --version; \
  fi

COPY --from=pre-builder /gems/ /gems/
COPY --from=pre-builder /app /app

WORKDIR /app

EXPOSE 3000
