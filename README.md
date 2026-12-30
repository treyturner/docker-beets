# docker-beets

Packages the upstream [`beetbox/beets`](https://github.com/beetbox/beets)
music manager on a Alpine base, optional build extras, and an entrypoint that
handles UID/GID mapping at runtime.

## Available Images

- [GHCR](https://github.com/treyturner/docker-beets/pkgs/container/beets): `ghcr.io/treyturner/beets`
- [Forgejo](https://forgejo.treyturner.info/treyturner/-/packages/container/beets): `forgejo.treyturner.info/treyturner/beets`
- [Docker Hub](https://hub.docker.com/r/treyturner/beets): `docker.io/treyturner/beets`

### Tag Strategy

- `vX.Y.Z` - builds that pin the upstream beets release tag (e.g. `v2.13.1`)
  - You want one of these. They're mutable, but always contain the specified version of beets.
  - Need a version not currently posted? Open an issue and I'd be happy to build and publish it.
- `latest` - updated automatically when the newest stable upstream release passes smoke tests and all three registries agree on its version tag
  - **Discouraged**, but provided for convenience if you don't require a specific version of beets
  - ⚠️ If you use this tag, pull, and recreate your container, you **WILL** eventually upgrade beets to a version that breaks one or more plugins and/or your config 😭
- `vX.Y.Z-dev` - latest dev image for beets X.Y.Z
  - A tested image staged before automatic promotion of the same digest to `vX.Y.Z`
- `vX.Y.Z-dev-<run_id>.<attempt_id>` - build-specific dev images for traceability
  - For debugging only, ie. helping me understand an issue you've reported

[Build and deliver Beets](.github/workflows/build-and-publish-dev.yaml) uses the [Dockerfile](Dockerfile) pin on pushes to main. Manual runs on main can select another stable upstream release (`vX.Y.Z`) with the same checks and promotion rules. The workflow checks the resolved source commit and CLI version. Rebuilding a release can refresh plugins without changing the Beets version. Older releases update only their own version and dev tags.

For a branch or commit, supply the expected CLI version (`X.Y.Z`). These builds receive only `ref-<commit>-dev` and its run-specific tag. A branch reporting the same version as a release is still a development build.

The isolated delivery job publishes the tested amd64 image by digest. On a partial failure, rerun the failed job while the shipment is retained. It verifies each destination and skips matching tags. A newer shipment for that version or a newer main checkout blocks a stale retry.

## Bundled Packages

### Beets + plugins

- The ubiquitous [`beets`](https://github.com/beetbox/beets)
- My [`tidalv1`](https://github.com/treyturner/beets-plugins/blob/main/plugins/tidalv1/README.md)
- My [`nohirescd`](https://github.com/treyturner/beets-plugins/blob/main/plugins/nohirescd/README.md)
- [Filetote 1.4.0](https://pypi.org/project/beets-filetote/1.4.0/) for Beets 2.14–2.15. Beets 2.4–2.13 builds use the [legacy fork pinned to `6c182af`](https://github.com/treyturner/beets-filetote/commit/6c182af870a495d55052d8520c8ff501b0010947).
- [edgars-supe](https://github.com/edgars-supe)'s [`importreplace`](https://github.com/edgars-supe/beets-importreplace)
- [Samik081](https://github.com/Samik081)'s [`beatport4`](https://github.com/Samik081/beets-beatport4)

### Python packages

- [`requests`](https://requests.readthedocs.io/en/latest/) (for [`lyrics`](https://beets.readthedocs.io/en/latest/plugins/lyrics.html), [`fetchart`](https://beets.readthedocs.io/en/latest/plugins/fetchart.html), ...)
- [`requests-oauthlib`](https://requests-oauthlib.readthedocs.io/en/latest/) (for [`beatport4`](https://github.com/Samik081/beets-beatport4), [`tidal`](https://beets.readthedocs.io/en/stable/plugins/tidal.html))
- [`beautifulsoup4`](https://beautiful-soup-4.readthedocs.io/en/latest/) (for [`lyrics`](https://beets.readthedocs.io/en/latest/plugins/lyrics.html))
- [`pyacoustid`](https://github.com/beetbox/pyacoustid) (for [`chroma`](https://beets.readthedocs.io/en/latest/plugins/chroma.html))
- [`pylast`](https://github.com/pylast/pylast) (for [`lastgenre`](https://beets.readthedocs.io/en/latest/plugins/lastgenre.html))
- [`python3-discogs-client`](https://github.com/joalla/discogs_client) (for [`discogs`](https://beets.readthedocs.io/en/stable/plugins/discogs.html))
- [`langdetect`](https://github.com/fedelopez77/langdetect) (for [`lyrics`](https://beets.readthedocs.io/en/latest/plugins/lyrics.html))
- [`flask`](https://flask.palletsprojects.com/en/stable/) (for [`web`](https://beets.readthedocs.io/en/latest/plugins/web.html))
- [`Pillow`](https://github.com/python-pillow/Pillow) (for [`fetchart`](https://beets.readthedocs.io/en/latest/plugins/fetchart.html), [`embedart`](https://beets.readthedocs.io/en/latest/plugins/embedart.html), ...)
- [`titlecase`](https://pypi.org/project/titlecase/) (for [`titlecase`](https://beets.readthedocs.io/en/stable/plugins/titlecase.html))

### Runtime tools

- [`ffmpeg`](https://github.com/FFmpeg/FFmpeg)
- [`chromaprint`](https://github.com/acoustid/chromaprint) (provides `fpcalc` to [`chroma`](https://beets.readthedocs.io/en/latest/plugins/chroma.html))
- [`curl`](https://curl.se/)
- [`imagemagick`](https://github.com/ImageMagick/ImageMagick)
- [`jq`](https://github.com/jqlang/jq)
- [`yq`](https://github.com/mikefarah/yq)

## Usage

### Environment variables

|        Variable        |                                                      Description                                                       |  Default  |
| :--------------------: | :--------------------------------------------------------------------------------------------------------------------: | :-------: |
|         `PUID`         |                                      Numeric user ID that the entrypoint creates                                       |   `99`    |
|         `PGID`         |                                      Numeric group ID that the entrypoint creates                                      |   `100`   |
|        `UMASK`         |                                           Mask applied before spawning beets                                           |  `0002`   |
|       `BEETSDIR`       |                                                Path to the beets config                                                | `/config` |
| `RUNTIME_APK_PACKAGES` | Space-separated list of Alpine packages<br>to install at runtime ([note!](#installing-additional-packages-at-runtime)) | _(none)_  |
| `RUNTIME_PIP_PACKAGES` | Space-separated list of Python packages<br>to install at runtime ([note!](#installing-additional-packages-at-runtime)) | _(none)_  |

### Bind mounts

| Container Path |                             Description                             |
| :------------: | :-----------------------------------------------------------------: |
|   `/config`    |  Beets configuration (`config.yaml`), state, and plugin artifacts   |
|   _(custom)_   | Library mount(s) of your choice, e.g. `-v /mnt/user/music:/library` |

### Running one-off commands

The container is suited for one-off commands; simply put it after the image name:

```bash
$ docker run --rm \
  -v "$(pwd)/config:/config" \
  -v "$(pwd)/library:/library" \
  ghcr.io/treyturner/beets:v2.13.1 \
  beet --version

beets version 2.13.1
```

### Interactive shell

The image ships with `bash` if you prefer to work with an interactive shell inside the container:

```bash
$ docker run --rm -it \
  -v "$(pwd)/config:/config" \
  -v "$(pwd)/library:/library" \
  ghcr.io/treyturner/beets:v2.13.1 \
  bash

b8afc450904c:/config$ beet --version
beets version 2.13.1
```

### Persisting a container

The default command launches the [`web` plugin](https://beets.readthedocs.io/en/stable/plugins/web.html)'s HTTP server. If no config exists, the entrypoint creates one with `web.host: 0.0.0.0` (required to reach the web UI from outside the container); otherwise it will **MODIFY** your config before starting the server by enabling the `web` plugin and ensuring the host binding is present.

```bash
$ docker run -d --rm --name beets \
  -p 8337:8337 \
  -v "$(pwd)/config:/config" \
  -v "$(pwd)/library:/library" \
  ghcr.io/treyturner/beets:v2.13.1

$ docker logs beets
 * Serving Flask app 'beetsplug.web'
 * Debug mode: off
WARNING: This is a development server. Do not use it in a production deployment. Use a production WSGI server instead.
 * Running on http://127.0.0.1:8337
Press CTRL+C to quit
```

Once started, you can access the UI at `http://ip.of.docker.host:8337`, or start a shell via:

```shell
$ docker exec -it beets bash
2edbccf027b4:/config# beet --version
beets version 2.13.1
```

### Installing additional packages at runtime

**⚠️ Note:** Runtime package installation happens during **every container start**, adding several seconds or more to startup time and requiring network access. For packages you always need, consider creating a custom image using the build-time `APK_RUNTIME_EXTRAS` and `USER_PIP_PACKAGES` build arguments instead.

You can install additional Alpine (apk) or Python (pip) packages at container startup using the `RUNTIME_APK_PACKAGES` and `RUNTIME_PIP_PACKAGES` environment variables. This is useful for adding dependencies needed by specific plugins or custom workflows without rebuilding the image.

```bash
# Install some additional packages before starting
$ docker run -d --name beets \
  -e RUNTIME_APK_PACKAGES="curl" \
  -e RUNTIME_PIP_PACKAGES="beets-alternatives" \
  -p 8337:8337 \
  -v "$(pwd)/config:/config" \
  -v "$(pwd)/library:/library" \
  ghcr.io/treyturner/beets:v2.13.1
```

### Database trouble?

You can add `sqlite` to the container to debug or resolve problems with the beets database.

```bash
# If container isn't running...
docker run -it --rm -w /config -e RUNTIME_APK_PACKAGES="sqlite" ghcr.io/treyturner/beets:v2.13.1 sqlite3 library.db

# With container running...
docker exec -it -w /config beets bash -c 'apk add --no-cache sqlite && sqlite3 library.db'
```

## Configuration

See the [import example and profiles](examples/treyturner/README.md) for library routing, plugin settings and automation overlays. Test on copies first because the example moves files, rewrites tags and can delete matching clutter.

Beets is extremely configurable; you'll want to read the [usage](https://beets.readthedocs.io/en/stable/reference/cli.html) and [configuration](https://beets.readthedocs.io/en/stable/reference/config.html) docs on how to create a `config.yaml` to put in `/config` and run the CLI to manage your library.

Make sure to set the `directory` setting in your config (e.g. `/library`) to match whatever mount you provide.

## Building Locally

```bash
docker build \
  --build-arg BEETS_REF=master \
  -t treyturner/beets:local-dev \
  .
```

### Supported build args

| Build Arg                | Description                                                                                                                        |
|--------------------------|------------------------------------------------------------------------------------------------------------------------------------|
| `PYTHON_VERSION`         | Python version to use, e.g. `3.14`                                                                                                |
| `PYTHON_BASE_SUFFIX`     | Python base image suffix, e.g. `alpine`                                                                                            |
| `BEETS_REF`              | The git ref of [`beetbox/beets`](https://github.com/beetbox/beets) to build (tag, branch, or SHA)                                 |
| `APK_BUILD_DEPS`         | Space-separated list of Alpine packages to install at build time                                                                   |
| `APK_RUNTIME_EXTRAS`     | Space-separated list of Alpine packages to include in the final image                                                             |
| `PIP_SOURCE_OVERRIDES`   | Space-separated overrides in the form `package=spec`, replacing entries in `DEFAULT_PIP_SOURCES`                                   |
| `USER_PIP_PACKAGES`      | Space-separated list of user Python packages (wheels). Must already exist on PyPI or a compatible index so they can be wheeled offline. |

### Upstream patches

Patch files in `patches/` are named for their upstream beets issue or pull request number. Each patch must have one entry in `patches/series` with an inclusive minimum beets version and, optionally, an exclusive maximum version:

```text
# patch      min-version  max-version
6781.diff    2.13.1
```

For example, changing that entry to `6781.diff 2.13.1 2.14.0` applies the patch to beets versions from 2.13.1 up to, but not including, 2.14.0. Versions use PEP 440 ordering, so development and release-candidate versions such as `2.14.0.dev0` and `2.14.0rc1` remain below the final `2.14.0` release. The build skips patches outside their range or already present upstream, and fails if an applicable patch cannot be applied cleanly.

#### Overriding default pip sources

Set `PIP_SOURCE_OVERRIDES` to point specific packages at alternative sources (e.g., Git forks) without editing the Dockerfile:

```bash
docker build \
  --build-arg PIP_SOURCE_OVERRIDES="beets-beatport4=git+https://github.com/you/beets-beatport4.git@testing" \
  -t treyturner/beets:test-fork .
```

For sources already specified as full VCS URLs (like `importreplace`, which defaults to `git+https://github.com/edgars-supe/beets-importreplace.git`), you need to match the exact token:

```bash
docker build \
  --build-arg PIP_SOURCE_OVERRIDES="git+https://github.com/edgars-supe/beets-importreplace.git=git+https://github.com/you/beets-importreplace.git@integration-tests" \
  -t treyturner/beets:test-importreplace .
```

Multiple overrides can be separated by spaces, as long as each value has no whitespace.

### Container Lifecycle Overview

Where each build argument and environment variable applies during the image build and container startup sequence.

```mermaid
%%{init: {'theme':'base','themeVariables':{
    'primaryColor':'#0f172a',
    'primaryBorderColor':'#94a3b8',
    'primaryTextColor':'#f8fafc',
    'secondaryColor':'#1e293b',
    'tertiaryColor':'#e2e8f0',
    'lineColor':'#2563eb',
    'fontFamily':'"Inter","Segoe UI",sans-serif'
  }}}%%
flowchart TD
  A1["<strong>Build Args</strong><br/>PYTHON_VERSION<br/>PYTHON_BASE_SUFFIX"] --> B0
  A2["<strong>Build Arg</strong><br/>APK_BUILD_DEPS"] --> B1
  A3["<strong>Build Arg</strong><br/>BEETS_REF"] --> B2
  A4["<strong>Build Arg</strong><br/>APK_RUNTIME_EXTRAS"] --> R1
  A5["<strong>Build Args</strong><br/>DEFAULT_PIP_PACKAGES<br/>USER_PIP_PACKAGES"] --> R2
  A6["<strong>Env. Vars</strong><br/>PUID<br/>PGID<br/>UMASK"] --> E1
  A7["<strong>Env. Vars</strong><br/>RUNTIME_APK_PACKAGES<br/>RUNTIME_PIP_PACKAGES"] --> E2
  A8["<strong>Build Args</strong><br/>DEFAULT_PIP_SOURCES<br/>PIP_SOURCE_OVERRIDES<br/>DEFAULT_PIP_PACKAGES<br/>USER_PIP_PACKAGES"] --> B3

  subgraph Docker Build
    direction LR
    subgraph Builder Stage
      B0["Select Python Base Image"] --> B1
      B1["apk add build deps<br/>+ APK_BUILD_DEPS"] --> B2
      B2["Clone beets<br/>Apply in-range patches"] --> B3
      B3["pip wheel into /wheels:<br/>beets, default srcs + pkgs<br/>+ USER_PIP_PACKAGES"]
    end

    subgraph Runtime Stage
      B3 --> R1["apk add runtime deps:<br/>ffmpeg, chromaprint, imagemagick, ...<br/>+ APK_RUNTIME_EXTRAS"]
      R1 --> R2["pip install from wheels:<br/>beets, default pkgs<br/>+ USER_PIP_PACKAGES"]
      R2 --> R3["Copy entry scripts & licenses"]
    end
  end

  subgraph Container Start
    direction TB
    R3 --> E1["docker-entrypoint.sh<br/>Sets up user/group and file mask"]
    E1 --> E2["Runtime Installs<br/><strong>Discouraged</strong><br/>apk add / pip install <strong>on EVERY START</strong> of:<br/>RUNTIME_APK_PACKAGES<br/>RUNTIME_PIP_PACKAGES"]
    E2 --> E3["Issued command<br/>or start-web.sh"]
  end

  classDef env fill:#f1f5f9,stroke:#475569,color:#0f172a;
  classDef builder fill:#dbeafe,stroke:#2563eb,color:#0f172a;
  classDef runtime fill:#dcfce7,stroke:#16a34a,color:#052e16;
  classDef start fill:#fef3c7,stroke:#d97706,color:#78350f;

  class A1,A2,A3,A4,A5,A6,A7,A8 env;
  class B0,B1,B2,B3 builder;
  class R1,R2,R3 runtime;
  class E1,E2,E3 start;
```

## Contributing

I made this because I needed it. Issue reports, PRs, suggestions and questions are welcome and appreciated, or feel free to fork and make it more your own.

## License

Build scripts/logic licensed via [The Unlicense](LICENSE).

Bundled software includes additional licenses:

- [`beets`](https://github.com/beetbox/beets) (MIT) — copy available in the image at `/usr/share/licenses/beets/LICENSE`.
- Alpine packages such as `ffmpeg`, `chromaprint`, and others ship their respective licenses in `/usr/share/licenses/`.

Review those notices to ensure your downstream use complies, especially with GPL/LGPL components like `ffmpeg`.
