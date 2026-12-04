# Images of Schplitt, built from the repository root:
#
#   podman build -f deploy/Dockerfile -t schplitt .
#   podman build -f deploy/Dockerfile --target push-gateway -t schplitt-push-gateway .
#
# (docker build takes the same arguments.) The first is the server with the
# web app; the second the push gateway (ADR 0008). Both run as a static
# binary on distroless, without a shell, as user 65532 ("nonroot").
#
# The build needs internet access: crates.io, the npm registry and jsDelivr,
# where Paraglide loads its plugins from. It builds for the machine's own
# architecture.
#
# CI publishes the images for amd64 and arm64 without a build engine
# (ADR 0010): .forgejo/workflows/images.yaml cross-compiles the binaries
# with the same versions of Rust, Node.js and pnpm as here, and
# deploy/assemble-images.sh lays them onto the base image as the final two
# stages describe. Those stages may only use FROM with a digest, COPY,
# ENV, EXPOSE and ENTRYPOINT, unless the script learns more.

# Web app: SvelteKit as a static SPA (web/build).
FROM docker.io/library/node:24.22.3-alpine3.24 AS web
# pnpm itself needs none of its install scripts, so npm runs none.
# Dependencies may only run the build scripts web/pnpm-workspace.yaml
# allows.
RUN npm install --global --ignore-scripts pnpm@12.23.0
WORKDIR /src/web
# Dependencies first, so changing the sources reuses this layer.
COPY web/package.json web/pnpm-lock.yaml web/pnpm-workspace.yaml web/.npmrc ./
RUN pnpm install --frozen-lockfile
COPY web/ ./
RUN pnpm build

# Server and push gateway. On Alpine, Rust links against musl statically,
# so the binaries need no C library at run time.
FROM docker.io/library/rust:1.100.0-alpine3.24 AS server
RUN apk add --no-cache musl-dev
WORKDIR /src/server
COPY server/ ./
# The caches keep downloaded crates and compiled dependencies between
# builds; the binaries are copied out because the target cache is not part
# of the image.
RUN --mount=type=cache,target=/usr/local/cargo/registry \
    --mount=type=cache,target=/src/server/target \
    cargo build --release --locked --bin schplitt --bin schplitt-push-gateway \
    && mkdir /out \
    && cp target/release/schplitt target/release/schplitt-push-gateway /out/

# Push gateway: holds the app's FCM and APNs credentials; mount them as
# files and name them in its variables (server/crates/push-gateway).
FROM gcr.io/distroless/static-debian13:nonroot@sha256:8ce6dd87e9823c5b48dcfb2c8604714ccb351ce59607327bcc4957448da279b5 AS push-gateway
COPY --from=server /out/schplitt-push-gateway /usr/local/bin/schplitt-push-gateway
EXPOSE 8090
ENTRYPOINT ["/usr/local/bin/schplitt-push-gateway"]

# Server with the web app; the default target, so it comes last. Its
# configuration comes from the environment, with the variables described
# in .env.example. Run `schplitt healthcheck` as the compose healthcheck:
# OCI images, which Podman builds by default, keep no HEALTHCHECK.
FROM gcr.io/distroless/static-debian13:nonroot@sha256:8ce6dd87e9823c5b48dcfb2c8604714ccb351ce59607327bcc4957448da279b5 AS schplitt
COPY --from=server /out/schplitt /usr/local/bin/schplitt
COPY --from=web /src/web/build /usr/share/schplitt/web
ENV STATIC_DIR=/usr/share/schplitt/web
EXPOSE 8080
ENTRYPOINT ["/usr/local/bin/schplitt"]
