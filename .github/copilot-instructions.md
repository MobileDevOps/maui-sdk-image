# Copilot Instructions

## Project Overview

Docker image to build the Android apps of .NET MAUI projects, published as `mobiledevops/maui-sdk-image` on Docker Hub. It is based on `mobiledevops/android-sdk-image` and adds the .NET SDK and the `maui-android` workload. `react-native-sdk-image`, `capacitor-sdk-image` and `vega-sdk-image` are sibling projects with the same structure.

The image contains the command `maui-build` (source: `bin/maui-build`). It finds the MAUI project and runs `dotnet publish` for its Android target framework, which creates the `.apk` and `.aab` files.

## Conventions

- One Dockerfile builds one image per .NET version. The stages `dotnet11` and `dotnet10` hold the versions, the build argument `DOTNET_MAJOR` selects one.
- The .NET 11 image is for `linux/amd64` and `linux/arm64`. `aapt2` of .NET for Android exists for x86_64 only, so arm64 hosts need x86_64 emulation (the arm64 CI jobs install it with `tonistiigi/binfmt`). The .NET 10 image is `linux/amd64` only: more of its Android build tools exist for x86_64 only.
- Pin every version, including the workload set. Verify downloads with a checksum.
- Python extracts the .NET archive, because GNU tar of Ubuntu 26.04 fails under the x86_64 emulation of Docker Desktop.
- Only Android can be built on Linux. Don't add iOS, Mac Catalyst or Windows workloads.
- Don't install files that builds need into `$HOME`: GitHub Actions sets another `HOME` in job containers. .NET is in `/usr/share/dotnet`.

## Testing

- `make lint` runs ShellCheck on the shell scripts
- `make test` (and `make test DOTNET=10`) builds the image, and creates and builds a sample app from the `maui` template

## Important Context

- The Git tag of a release is the SDK version of the newest .NET version. The image tags come from the versions in the Dockerfile.
- The version numbers are repeated in `README.md`.
- .NET and the Android SDK are licensed by Microsoft and Google, not under the MIT license of this repository.
