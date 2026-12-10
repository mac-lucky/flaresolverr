# FlareSolverr's own image, with the packages it was built from brought up to
# date. Upstream rebuilds only when it cuts a release, which leaves the bundled
# Chromium months behind Debian's security updates.
#
# Renovate moves both lines in one PR; the merge is tagged as this version.
ARG FLARESOLVERR_VERSION=v3.5.2
ARG FLARESOLVERR_DIGEST=sha256:c80ae007ce2ccdcd217a12426e4f039ef763ff90738c808d38810c3e59323767

# The interpreter in the upstream image is the same docker.io/python build,
# frozen at the patch release of the day. Only the interpreter and the standard
# library are taken from here; site-packages stays upstream's.
FROM python:3.11-slim-bookworm@sha256:ef56ae98435cc40d8a27020b0b32a9941515acd5840f0fba34858bb34dd362d1 AS python
RUN rm -rf /usr/local/lib/python3.11/site-packages

FROM flaresolverr/flaresolverr:${FLARESOLVERR_VERSION}@${FLARESOLVERR_DIGEST}

USER root

COPY --from=python /usr/local/bin/python3.11 /usr/local/bin/python3.11
COPY --from=python /usr/local/lib/libpython3.11.so.1.0 /usr/local/lib/libpython3.11.so.1.0
COPY --from=python /usr/local/lib/python3.11 /usr/local/lib/python3.11

# Upstream pins these two in requirements.txt at versions with known
# advisories. Both are drop-in newer releases; drop a line once upstream's pin
# has caught up.
# renovate: datasource=pypi depName=certifi
ARG CERTIFI_VERSION=2026.11.20
# renovate: datasource=pypi depName=urllib3
ARG URLLIB3_VERSION=2.8.0
# setuptools and wheel are build tools that carry vendored copies of old
# packages, and nothing imports them at run time.
RUN pip install --no-cache-dir --no-deps \
        "certifi==${CERTIFI_VERSION}" "urllib3==${URLLIB3_VERSION}" && \
    pip uninstall -y setuptools wheel

# Chromium, libbrotli and the rest come from Debian security.
#
# Upstream moves chromedriver from /usr/bin to /app, where FlareSolverr looks
# for it and patches it in place, so it has to belong to the flaresolverr user.
# The upgrade puts the new one back in /usr/bin: without the mv, FlareSolverr
# would start the old driver against the new browser and fail. The last line
# fails the build if the two ever differ.
# PKG_REFRESH is new on every CI build, so this RUN never comes from the layer cache.
ARG PKG_REFRESH
RUN apt-get update && \
    DEBIAN_FRONTEND=noninteractive apt-get upgrade -y --with-new-pkgs --no-install-recommends && \
    rm -rf /var/lib/apt/lists/* && \
    if [ -e /usr/bin/chromedriver ]; then \
        mv /usr/bin/chromedriver /app/chromedriver && \
        chown flaresolverr:flaresolverr /app/chromedriver; \
    fi && \
    [ "$(dpkg-query -W -f '${source:Upstream-Version}' chromium)" = "$(/app/chromedriver --version | cut -d' ' -f2)" ]

USER flaresolverr

LABEL org.opencontainers.image.source="https://github.com/mac-lucky/flaresolverr"
LABEL org.opencontainers.image.description="FlareSolverr with current Debian security updates"
