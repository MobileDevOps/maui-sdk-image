![.NET MAUI Docker Image: build Android apps with .NET MAUI in your CI with one command](docs/images/social-preview.png)

# Docker image for .NET MAUI

[![Build](https://github.com/MobileDevOps/maui-sdk-image/actions/workflows/staging.yaml/badge.svg)](https://github.com/MobileDevOps/maui-sdk-image/actions/workflows/staging.yaml)
[![Docker image version](https://img.shields.io/docker/v/mobiledevops/maui-sdk-image?sort=semver&label=version)](https://hub.docker.com/r/mobiledevops/maui-sdk-image/tags)
[![Docker pulls](https://img.shields.io/docker/pulls/mobiledevops/maui-sdk-image)](https://hub.docker.com/r/mobiledevops/maui-sdk-image)
[![License: MIT](https://img.shields.io/github/license/MobileDevOps/maui-sdk-image)](LICENSE)

Build the Android app of your [.NET MAUI](https://dotnet.microsoft.com/apps/maui) project in your CI pipeline, without installing .NET, workloads, the Android SDK or a JDK. The image contains all of them, and creates the `.apk` and `.aab` files with one command.

There is one image for each supported .NET version: .NET 11 for `linux/amd64` and `linux/arm64`, and .NET 10 LTS for `linux/amd64`.

## Quick start

Run this in the folder of your MAUI app:

```sh
docker run --rm -v "$PWD:/home/mobiledevops/app" mobiledevops/maui-sdk-image:11.0.101 maui-build
```

For a project with `net10.0-android`, use `mobiledevops/maui-sdk-image:10.0.405`.

You get the signed app for Google Play and for direct installs:

```text
bin/Release/net11.0-android/publish/com.example.myapp-Signed.aab
bin/Release/net11.0-android/publish/com.example.myapp-Signed.apk
```

Without your own keystore, .NET signs the files with a debug key. [Sign your app](#sign-your-app) before you upload it to Google Play.

### You don't have a MAUI app yet?

Create one from the template with the image:

```sh
docker run --rm -v "$PWD:/home/mobiledevops/app" mobiledevops/maui-sdk-image:11.0.101 \
  dotnet new maui --name MyApp
```

## Build your app with `maui-build`

`maui-build` runs `dotnet publish` with the right settings:

1. Finds the project with an Android target framework in the current folder or its subfolders
2. Selects the Android target framework of the .NET version of the image, for example `net11.0-android`
3. Restores the NuGet packages and publishes the app
4. Lists the created `.apk` and `.aab` files

| Command | Result |
|---|---|
| `maui-build` | Release `.aab` and `.apk` |
| `maui-build --debug --format apk` | Debug `.apk` |
| `maui-build src/MyApp/MyApp.csproj` | Builds this project, if the folder contains more than one |

| Option | Description |
|---|---|
| `--format <formats>` | `apk`, `aab` or `"apk;aab"`, sets `AndroidPackageFormats` |
| `--framework <tfm>` | Target framework, for example `net10.0-android` |
| `--output <folder>` | Folder for the files, instead of `bin/<configuration>/<tfm>/publish`. Use it instead of `-o`, so that `maui-build` finds the files |
| `-- <arguments>` | Passes all further arguments to `dotnet publish` |

You can also run every step yourself. `dotnet` works as usual in the image:

```sh
dotnet publish MyApp.csproj -f net11.0-android -c Release
```

### Set the version

```sh
maui-build -- -p:ApplicationDisplayVersion=1.4.0 -p:ApplicationVersion=42
```

### Sign your app

Pass your keystore and its passwords as [MSBuild properties](https://learn.microsoft.com/dotnet/maui/android/deployment/publish-cli). The `env:` prefix reads a password from an environment variable, so it doesn't appear in your logs:

```sh
maui-build -- \
  -p:AndroidKeyStore=true \
  -p:AndroidSigningKeyStore=release.keystore \
  -p:AndroidSigningKeyAlias=upload \
  -p:AndroidSigningStorePass=env:KEYSTORE_PASSWORD \
  -p:AndroidSigningKeyPass=env:KEY_PASSWORD
```

## What's inside

| Component | `11`, `11.0.101`, `latest` | `10`, `10.0.405` |
|---|---|---|
| .NET SDK | 11.0.101 | 10.0.405 LTS |
| Workload | `maui-android`, workload set 11.0.101.2 | `maui-android`, workload set 10.0.405.2 |
| Platforms | `linux/amd64`, `linux/arm64` | `linux/amd64` |
| Android SDK | platforms 36, 36.1, 37.0 and 37.2, build tools 36.1.0 and 37.0.0 | same |
| JDK | OpenJDK 21 (`JAVA_HOME`), OpenJDK 25 | same |
| Base image | [`mobiledevops/android-sdk-image:37.0.0`](https://github.com/MobileDevOps/android-sdk-image), Ubuntu 26.04 | same |

.NET is in `/usr/share/dotnet`, the Android SDK in `/opt/android-sdk-linux` (`ANDROID_HOME`). The image turns off the .NET CLI telemetry. Set `DOTNET_CLI_TELEMETRY_OPTOUT=0` to turn it on again.

Only Android apps can be built on Linux. Build the iOS and Mac Catalyst apps on macOS, and the Windows app on Windows. The template of `dotnet new maui` already selects the target frameworks by operating system.

### Tags

[Image tags](https://hub.docker.com/r/mobiledevops/maui-sdk-image/tags) follow the .NET SDK version. `11` and `10` point to the newest SDK of this .NET version, `latest` to the newest .NET version. Use the full SDK version in your CI, so that a new release doesn't change your build.

## Use it in your CI

NuGet downloads the packages of your app on every build. Cache `~/.nuget/packages` to make your builds faster.

### GitHub Actions

```yaml
# .github/workflows/build.yaml
name: Build

on: push

jobs:
  build:
    runs-on: ubuntu-latest
    container: mobiledevops/maui-sdk-image:11.0.101
    steps:
      - uses: actions/checkout@v7
      - uses: actions/cache@v6
        with:
          path: ~/.nuget/packages
          key: nuget-${{ hashFiles('**/*.csproj') }}
      - run: maui-build
      - uses: actions/upload-artifact@v7
        with:
          name: android
          path: |
            **/bin/Release/*/publish/*-Signed.aab
            **/bin/Release/*/publish/*-Signed.apk
```

[Running jobs in a container](https://docs.github.com/en/actions/how-tos/write-workflows/choose-where-workflows-run/run-jobs-in-a-container)

### GitLab CI/CD

```yaml
# .gitlab-ci.yml
image: mobiledevops/maui-sdk-image:11.0.101

variables:
  NUGET_PACKAGES: "$CI_PROJECT_DIR/.nuget/packages"

stages:
  - build

android_build:
  stage: build
  cache:
    key:
      files:
        - "**/*.csproj"
    paths:
      - .nuget/packages
  script:
    - maui-build
  artifacts:
    paths:
      - "**/bin/Release/*/publish/*-Signed.*"
```

[Docker executor](https://docs.gitlab.com/runner/executors/docker/)

### Azure Pipelines

```yaml
# azure-pipelines.yml
pool:
  vmImage: ubuntu-latest

container: mobiledevops/maui-sdk-image:11.0.101

steps:
  - script: maui-build --output $(Build.ArtifactStagingDirectory)
  - publish: $(Build.ArtifactStagingDirectory)
    artifact: android
```

[Container jobs](https://learn.microsoft.com/azure/devops/pipelines/process/container-phases)

### CircleCI

```yaml
# .circleci/config.yml
version: 2.1

jobs:
  build:
    docker:
      - image: mobiledevops/maui-sdk-image:11.0.101
    steps:
      - checkout
      - run:
          name: MAUI Android build
          command: maui-build --output dist
      - store_artifacts:
          path: dist

workflows:
  build:
    jobs:
      - build
```

[Docker execution environment](https://circleci.com/docs/guides/execution-managed/using-docker/)

## Run it on arm64

The .NET 11 image is available for `linux/amd64` and `linux/arm64`. .NET runs natively on arm64, but Microsoft publishes `aapt2`, which compiles the Android resources, for x86_64 only. The arm64 image contains the libraries for it, but your host has to emulate x86_64:

- **Docker Desktop on a Mac:** works by default.
- **Linux on arm64**, for example the `ubuntu-24.04-arm` runners of GitHub: install the emulation once with

  ```sh
  docker run --privileged --rm tonistiigi/binfmt --install amd64
  ```

The .NET 10 image is `linux/amd64` only, because more build tools of .NET 10 for Android exist for x86_64 only. Run it on an x86_64 machine: under the x86_64 emulation of Docker Desktop on a Mac, `aapt2` crashes and the build stops responding.

## Solve common problems

| Message | Solution |
|---|---|
| `No .NET MAUI project with an Android target framework` | Run `maui-build` in the folder of your app, or add the path of the `.csproj` file |
| `… has no target framework net11.0-android` | Use the image of the .NET version of your project, for example `10.0.405` for `net10.0-android`, or set `--framework` |
| `Found more than one Android project` | Add the `.csproj` file to build, for example `maui-build src/MyApp/MyApp.csproj` |
| `XA0111: Unsupported version of AAPT2` on arm64 | Your host can't run x86_64 programs. Install the emulation, see [Run it on arm64](#run-it-on-arm64) |
| `NETSDK1147: To build this project, the following workloads must be installed` | The project needs a workload other than `maui-android`. Install it with `dotnet workload install <id> --version $MAUI_WORKLOAD_VERSION` in your CI or in your own image |

## Development

| Command | Description |
|---|---|
| `make build` | Builds the .NET 11 image, `make build DOTNET=10` the .NET 10 image |
| `make lint` | Checks the shell scripts with [ShellCheck](https://www.shellcheck.net) |
| `make test` | Builds the image and uses it to create and build a [sample app](test/run.sh), also with `DOTNET=10` |
| `make run` | Opens a shell in the image |
| `make social-preview` | Renders the [image](docs/images/social-preview.html) at the top of this page with Google Chrome |

Every pull request builds and tests the .NET 11 image on amd64 and arm64, and the .NET 10 image on amd64. Pushing a Git tag with the .NET 11 SDK version publishes them to Docker Hub.

Contributions are welcome. Please read the [contributing guide](.github/CONTRIBUTING.md) and the [code of conduct](.github/CODE_OF_CONDUCT.md) first. The [changelog](CHANGELOG.md) lists all changes.

## License

The files in this repository are under the [MIT](LICENSE) license.

The image contains .NET, which is © Microsoft and licensed under the [MIT license](https://github.com/dotnet/sdk/blob/main/LICENSE.TXT), and the Android SDK, which is licensed under the [Android Software Development Kit License Agreement](https://developer.android.com/studio/terms). By using the image, you agree to these terms. This project is not affiliated with Microsoft or Google. .NET and .NET MAUI are trademarks of Microsoft Corporation. Android is a trademark of Google LLC.
