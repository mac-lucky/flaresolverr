# flaresolverr

[FlareSolverr](https://github.com/FlareSolverr/FlareSolverr) with current Debian
security updates.

FlareSolverr drives a Chromium that loads whatever page it is sent, and the
upstream image is rebuilt only when upstream cuts a release. In between, its
Chromium falls behind the fixes Debian has already shipped. This image starts
from the upstream one, upgrades its packages, and changes nothing else about how
it runs: same user, entrypoint, port and settings.

```bash
docker run -d --name flaresolverr -p 127.0.0.1:8191:8191 ghcr.io/mac-lucky/flaresolverr
```

The API has no authentication, so do not publish the port to a network you do
not control. Configuration is in the
[upstream README](https://github.com/FlareSolverr/FlareSolverr#environment-variables).

## Tags

`3.5.2` is FlareSolverr 3.5.2 and is rebuilt in place when Debian ships a fix;
each rebuild also gets its own `3.5.2-rN`. Pin a digest to hold one build.
Images are built for amd64 and arm64.
