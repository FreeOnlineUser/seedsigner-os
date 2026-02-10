# Building SeedSignerOS on Windows

These notes document Windows-specific workarounds. On Linux/macOS, the standard build process from [docs/building.md](docs/building.md) should work without these extra steps.

## Windows-Specific Issues

| Issue | Cause | Linux/macOS? |
|-------|-------|--------------|
| CRLF line endings | Git for Windows converts LF→CRLF | No |
| Broken symlinks | Git for Windows converts symlinks to text files | No |
| Docker I/O errors | Windows↔Docker filesystem issues | Rare |
| Submodule mismatch | Same on all platforms | Yes |

## Prerequisites

- **Docker Desktop** installed and running (easiest option for Windows)
- Git for Windows
- ~30 GB free disk space
- 1-2 hours for first build

---

## Quick Start (Do This First Time)

```powershell
# 1. Clone the repo
git clone --recursive https://github.com/SeedSigner/seedsigner-os.git
cd seedsigner-os

# 2. Checkout a stable release (0.8.0 recommended)
git checkout 0.8.0

# 3. Sync the buildroot submodule to the correct version
cd opt/buildroot
git fetch origin
git checkout 165046699ae0799a359466ce73d124127df77554
cd ../..

# 4. FIX LINE ENDINGS - Critical for Windows!
# Main repo
git config core.autocrlf input
git rm --cached -r .
git reset --hard HEAD

# Buildroot submodule
cd opt/buildroot
git config core.autocrlf input
git rm --cached -r .
git reset --hard HEAD
cd ../..

# 5. Edit docker-compose.yml - replace the volumes section with:
```

Edit `docker-compose.yml` to use Docker named volumes (prevents I/O errors):

```yaml
services:
  build-images:
    build:
      context: .
      dockerfile: Dockerfile
    volumes:
      - ./opt:/opt
      - ./images:/images
      - ccache:/root/.cache/ccache
      - buildroot-ccache:/root/.buildroot-ccache
    command: "${SS_ARGS:---no-op}"

volumes:
  ccache:
  buildroot-ccache:
```

```powershell
# 6. Build with your custom SeedSigner branch
$env:SS_ARGS="--pi02w --app-repo=https://github.com/YOUR_USER/seedsigner --app-branch=YOUR_BRANCH"
docker compose up --force-recreate --build

# Wait 1-2 hours for first build...
# Output image will be in: seedsigner-os/images/
```

---

## Rebuilding with Different Branches (Fast - ~5-10 min)

After the first build completes, use `--no-clean` to skip recompiling the toolchain:

```powershell
$env:SS_ARGS="--pi02w --no-clean --app-repo=https://github.com/YOUR_USER/seedsigner --app-branch=ANOTHER_BRANCH"
docker compose up --force-recreate --build
```

---

## Board Options

| Board | Flag | Notes |
|-------|------|-------|
| Pi Zero / Zero W | `--pi0` | Original SeedSigner |
| Pi Zero 2 W / Pi 3B | `--pi02w` | Faster, recommended |
| Pi 4 | `--pi4` | Most powerful |
| All boards | `--all` | Builds all images |

---

## Troubleshooting

### "exec ./build.sh: no such file or directory" or "$'\r': command not found"
**Cause:** Windows CRLF line endings breaking Linux scripts
**Fix:** Run the line ending fix commands in step 4 above

### "ERROR: No hash found for gcc-13.3.0.tar.xz"
**Cause:** The buildroot submodule is on the wrong commit (main branch instead of the 0.8.0 release version). The main branch uses GCC 13.x but the hash file only contains hashes for older versions.
**Fix:**
```bash
# Check what commit 0.8.0 expects
git ls-tree 0.8.0 opt/buildroot
# Should show: 160000 commit 165046699ae...

# Manually checkout the correct commit
cd opt/buildroot
git fetch origin
git checkout 165046699ae0799a359466ce73d124127df77554

# Then fix CRLF for this version
git config core.autocrlf input
git rm --cached -r .
git reset --hard HEAD
cd ../..
```

### "ERROR: No hash found for gcc-11.3.0.tar.xz" (even with correct buildroot)
**Cause:** Git for Windows doesn't handle symlinks properly. Hash files like `gcc-initial.hash` are supposed to be symlinks to `../gcc.hash`, but Git converts them to plain text files containing the path.
**Fix:**
```bash
# Copy the actual hash file over the broken symlink references
cd opt/buildroot/package/gcc
cp gcc.hash gcc-initial/gcc-initial.hash
cp gcc.hash gcc-final/gcc-final.hash
```

### "Input/output error" or ccache errors
**Cause:** Windows ↔ Docker filesystem issues
**Fix:**
1. Use Docker named volumes (step 5)
2. Reset corrupted files: `cd opt && rm -rf rootfs-overlay && git checkout -- rootfs-overlay`
3. If still failing: In Docker Desktop, delete containers and volumes as a last resort

### "error: option -C not recognized" (python-pillow build failure)
**Cause:** The pillow package makefile uses `-C--build-option=` flags that require newer pip, but buildroot's pip doesn't support them. This affects all platforms, not just Windows.
**Fix:** Edit `opt/external-packages/python-pillow-ep/python-pillow_ep.mk` and remove all `-C--build-option=` prefixes. Change lines like:
```
PYTHON_PILLOW_EP_BUILD_OPTS = -C--build-option=build_ext -C--build-option=--disable-platform-guessing
```
To:
```
PYTHON_PILLOW_EP_BUILD_OPTS = build_ext --disable-platform-guessing
```
Apply the same pattern throughout the file (remove `-C--build-option=` from all options).

### "Unable to connect to deb.debian.org"
**Cause:** Docker networking issue
**Fix:** Restart Docker Desktop and try again

### "find: '/output/target/usr/lib/python3.12': No such file or directory" or "python3.12: not found"
**Cause:** The `post-build.sh` script was updated for Python 3.12 on main branch, but the 0.8.0 tag's buildroot uses Python 3.10. The file wasn't properly reset when checking out the tag.
**Fix:**
```bash
# Reset post-build.sh to the 0.8.0 version
git checkout 0.8.0 -- opt/pi02w/board/post-build.sh
```

---

## GitHub Issues
- CRLF line ending issue reported: https://github.com/SeedSigner/seedsigner-os/issues/103
