# Build and test
Run from the repository root.

## Build
On Arch (`pacman -S --needed archiso base-devel git`), as root:

    scripts/build-local-repo.sh    # brave-bin and calamares from the AUR
    scripts/build-iso.sh           # output in out/

On other systems with Docker or Podman: `scripts/build-in-container.sh`

## Test
    scripts/test-qemu.sh iso caxolos.iso disk.qcow2   # 4 GB VM, needs KVM
    scripts/test-qemu.sh disk disk.qcow2              # boot the installed system
    scripts/boot-test.sh caxolos.iso 60               # headless boot screenshot
    scripts/measure-guest.sh                          # inside the VM, 2 minutes after login

## Releases
The `Build CaxolOS ISO` workflow publishes a nightly on pushes to `main` that touch the OS.
Run it manually with a channel and version (for example `alpha`, `1.2.0`) for a tagged release.
ISOs are split at 1900 MiB because of GitHub's 2 GiB file limit.

## Website
`website/` is plain HTML, CSS and JS, published from the root of the `caxolos/caxolos.github.io` repo (copy changes there). Preview: `python3 -m http.server -d website`.
The fallback version and checksum are at the top of `website/app.js`; update them for each release.
