# SongSelect to PowerPoint Converter
A simple web app that converts SongSelect lyric .txt files into PowerPoint .pptx files.
Can be run locally or as a Docker container.

<img src="assets/OHC-SSLC-Main-Combined.png" max-width=80% height=auto title="Lyric Converter App Screenshot">  

> [!CAUTION]
> While this app is a web app, it is designed to be run locally or behind a reverse proxy (preferrably with authentication) and not designed to be exposed to the public internet. Do so at your own risk.

# App Use
  * Add up to 10 SongSelect lyric .txt files at a time
  * Click "Convert to PPTX"
  * Downloaded as a .zip containing the .pptx files  

<img src="assets/OHC-SSLC-FilesSelected-Combined.png" max-width=80% height=auto title="Lyric Converter App Screenshot 2">  

# PPT Slide Formatting
PPT slides are formatted as follows...
  * 16:9 format
  * Solid black background
  * Title slide with proper CCLI copyright formatting
  * Lyric slide follow the title slide with text centered in the top half of the slide  

<img src="assets/OHC-SSLC-PPTX.png" max-width=80% height=auto title="PPTX File Example">  

# SongSelect TXT File Format
SongSelect provides lyrics as a standardized .txt file download. This app is designed to use the default lyric file formatting without any modifications. The txt file can be downloaded from the Lyrics tab as seen in the screenshot below.  

> [!NOTE]
> A SongSelect login is required to download lyrics.  

<img src="assets/SongSelect-Example.png" max-width=80% height=auto title="SongSelect File Download Example">  

# Run the App
> [!IMPORTANT]
> The title slide includes formatted copyright info [as required by CCLI](https://ccli.com/us/en/5-questions) when displaying lyrics. In order to use your CCLI Copyright License number, set an environment variable for `CCLI_LIC_NUM` or else it will be displayed as "None".  

## Run Locally
(Requires Python 3.13 or 3.14; Python 3.14 is used in the container.)
  * Clone the repo
  * Create a virtual environment, then run `python -m pip install --upgrade --require-hashes -r app/requirements-pip.txt` before installing dependencies with `python -m pip install --require-hashes -r app/requirements.txt`
  * Set an environment variable for your CCLI Copyright License number
    * Example: `CCLI_LIC_NUM=abc123`
  * Navigate into the `/app` directory
  * Start Flask with `python3 webapp.py`  

## Run As a Docker Container
An example Docker compose file is included in this repo.  
Start the container using compose with...
```
docker compose up -d
```

Or run directly from Docker with...
```
docker pull ghcr.io/onehopeatl/songselect_lyric_converter:latest
docker run -e "CCLI_LIC_NUM=abc123" -p 127.0.0.1:8080:8080 --name lyric-converter ghcr.io/onehopeatl/songselect_lyric_converter:latest
```  

## Security and maintenance

Runtime dependencies, including indirect dependencies, are pinned with SHA-256
hashes in `app/requirements.txt`. The direct requirements are in
`app/requirements.in`. To review and refresh them using Python 3.14:

```sh
python -m pip install --upgrade --require-hashes -r app/requirements-pip.txt
python -m pip install pip-tools==7.6.2 pip-audit==2.10.1
# Review and update the versions in app/requirements.in first.
pip-compile --upgrade --generate-hashes --strip-extras --index-url https://pypi.org/simple --no-emit-index-url --no-emit-trusted-host --output-file app/requirements.txt app/requirements.in
python -m pip install --require-hashes -r app/requirements.txt
python -m pip check
python -m unittest discover -s tests -v
python -m pip_audit --strict --disable-pip --require-hashes -r app/requirements-pip.txt -r app/requirements.txt
```

CI runs conversion/security regression tests and a dependency audit before
publishing, including a container scan that fails on high or critical vulnerabilities
except the narrowly scoped, documented findings in `.grype.yaml`. A separate workflow checks Python 3.13 and 3.14 and the container on
pull requests and weekly. Scheduled and manually triggered security runs also
scan the published `latest` image for both AMD64 and ARM64, independently of the
fresh build. Published-image scans apply the same exceptions, fail on other high or critical
findings, and log the
scanned digests. They do not publish images or create update pull requests.
Dependency updates are managed manually using the
commands above.

Uploads are limited to ten UTF-8 `.txt` files, 256 KiB per file and 10 MiB per
request. Songs must have 1–200 lyric sections and lines no longer than 4,000
characters. Each request uses an isolated temporary directory, removed before
the ZIP download starts; the download spool closes after the response finishes.
Song titles are sanitized for output filenames; duplicate titles receive suffixes.
Errors display on the upload page without exposing internal exception details.

The app does not provide authentication. Keep it local or behind an authenticated
reverse proxy. Both Docker examples bind to loopback by default. The compose
example also uses a read-only filesystem, a bounded temporary filesystem, and
no Linux capabilities; the image runs as an unprivileged user.

Forwarded headers are ignored by the app by default. The compose example enables
one trusted reverse proxy with `TRUSTED_PROXY_COUNT=1`; use `0` for direct access.
For other deployments,
set `TRUSTED_PROXY_COUNT` to the exact number of trusted forwarding proxies
(usually `1`). Gunicorn is a server, so it does not count as another proxy. Only
enable this when direct access to the app is blocked and the proxy replaces
client-supplied forwarding headers so that the trusted entries in
`X-Forwarded-For` and `X-Forwarded-Proto` cannot be forged. Forwarded host,
port, and prefix headers are never trusted. Preserve the original `Host` header
at the proxy. Optionally set `TRUSTED_HOSTS` to a comma-separated host allowlist,
such as `lyrics.example.org,localhost` (without URL schemes or ports).

Fresh builds pull the current Python 3.14 Alpine base and apply Alpine package
updates. Builds require Python 3.14.10 or newer and zlib 1.4 or newer.
After publishing a rebuilt image,
existing containers only receive the changes after pulling and recreating them:

```sh
docker compose pull
docker compose up -d --force-recreate
```

Pip is explicitly pinned with a wheel hash in `app/requirements-pip.txt`, upgraded
before dependency installation in container builds and CI, and included in the
dependency audit. Keep this file current along with the runtime lockfile. New or existing virtual environments must run the pip bootstrap command above.
Use Python 3.13 or 3.14 for this project.

### Manual security verification

Run these commands from the repository root. Local Python checks and container
checks cover different components: a passing Python dependency scan does not
clear the Python interpreter or OS libraries inside an image.

1. Prepare the local environment. If `.venv` does not exist, create it with
   `uv venv --python 3.14 --seed .venv` first. Check the Python patch version as well as
   its minor version; an existing environment is not upgraded by editing `.snyk`.

   ```sh
   .venv/bin/python --version
   .venv/bin/python -m pip install --upgrade --require-hashes -r app/requirements-pip.txt
   .venv/bin/python -m pip install --require-hashes -r app/requirements.txt
   .venv/bin/python -m pip check
   .venv/bin/python -m unittest discover -s tests -v
   ```

2. Check application code and Python dependencies with the installed Snyk CLI.
   If authentication returns HTTP 401, run `snyk auth` and finish browser sign-in.
   `--command` selects the populated local environment; the language setting in
   `app/.snyk` selects Python for hosted repository scans.

   ```sh
   snyk code test
   snyk test --all-projects --command=.venv/bin/python
   snyk test --file=app/requirements-pip.txt --package-manager=pip --command=.venv/bin/python
   ```

   For an independent advisory check without adding audit-tool dependencies to
   the application's environment:

   ```sh
   uv tool run --from pip-audit==2.10.1 pip-audit --strict --disable-pip --require-hashes -r app/requirements-pip.txt -r app/requirements.txt
   ```

3. Scan the published image with Podman. On macOS, use `podman info` to check the
   VM and run `podman machine start` if it is stopped. The scanner image below
   matches the pin in the security workflow; update both when updating Grype.
   Repeat the pull/export/scan commands with `scan_arch=amd64` and
   `scan_arch=arm64`. The exported image is scanned without executing its code,
   so cross-architecture scanning does not need CPU emulation.

   ```sh
   image=ghcr.io/onehopeatl/songselect_lyric_converter:latest
   scanner_image=docker.io/anchore/grype@sha256:6b06708b036f74b2cd70e94b706b4586af96d1932e6ac46255940b2e39dd44a9
   scan_dir=$(mktemp -d)
   scan_arch=arm64
   podman pull --platform="linux/$scan_arch" "$image"
   podman image inspect "$image" --format '{{.Architecture}} {{json .RepoDigests}}'
   podman save --format docker-archive -o "$scan_dir/image.tar" "$image"
   podman run --rm -v "$scan_dir:/scan:ro" -v "$PWD/.grype.yaml:/scan-policy.yaml:ro" "$scanner_image" docker-archive:/scan/image.tar --config /scan-policy.yaml --fail-on high --show-suppressed
   ```

   Record the scanned digest: `latest` can change, and pulling a new image does
   not update an already-running container. In the GitHub workflow, Docker's
   export must also specify `--platform` to match the selected pull platform.

4. Compare the published image with a fresh build. `--pull=always` refreshes the
   base, and `--no-cache` reruns the existing Alpine package-upgrade step.

   ```sh
   podman build --pull=always --no-cache -t localhost/ohc-lyrics-check .
   podman run --rm --read-only --tmpfs /tmp:size=128m,mode=1777 --cap-drop ALL --security-opt no-new-privileges -v "$PWD/tests:/tests:ro" localhost/ohc-lyrics-check python /tests/smoke_container.py
   podman save --format docker-archive -o "$scan_dir/image.tar" localhost/ohc-lyrics-check
   podman run --rm -v "$scan_dir:/scan:ro" -v "$PWD/.grype.yaml:/scan-policy.yaml:ro" "$scanner_image" docker-archive:/scan/image.tar --config /scan-policy.yaml --fail-on high --show-suppressed
   ```

   A passing smoke test confirms conversion works with the runtime hardening;
   it does not replace the vulnerability scan. Review each reported component,
   installed/fixed version, vendor advisory, and whether the affected feature
   is used. Grype exit code 2 with a completed report means findings met the
   configured severity threshold. Pull, export, authentication, or database
   download errors mean the check did not complete. Do not interpret either
   kind of failure as a clean scan.

In GitHub Actions, inspect the first failed step in each job. The `check` matrix
covers Python packages and tests, `container` covers a fresh build, and
`published-container` covers the registry image. Fixes to the published image
require publishing a rebuilt image and recreating the deployed container.

The scan policy in `.grype.yaml` documents four unreachable High SQLite findings
reviewed on 2026-11-10. Each exception matches one CVE and only the Alpine
`sqlite-libs` package at version `3.53.4-r0`. The converter has no database code;
the affected features are the absent SQLite CLI, changeset APIs, and FTS5. These
are accepted exceptions, not patched vulnerabilities. Reassess them when SQLite
changes or database functionality is added. Other SQLite findings and new CVEs
remain subject to the normal scan policy. `--show-suppressed` keeps exceptions
visible in scan output; omit `--config /scan-policy.yaml` to scan without this
policy inside the scanner container.
