# Dependency-Check image

The `Dockerfile` builds the amd64 and arm64 variants. Build and publish them as one multi-platform tag with Buildx:

```sh
docker buildx build \
  --platform linux/amd64,linux/arm64 \
  --tag conchoid/dependency-check:v13.0.0-2-trixie \
  --push .
```

The Dockerfile selects the matching Git LFS source image and Temurin JDK archive for each target architecture. The NVD database in `data/` is shared by both variants; see [UPDATE_DB.md](UPDATE_DB.md) for its maintenance procedure.

After publishing, verify the platforms in the manifest:

```sh
docker buildx imagetools inspect conchoid/dependency-check:v13.0.0-2-trixie
```
