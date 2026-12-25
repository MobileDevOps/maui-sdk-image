# Contributing

Thank you for your interest in contributing! Please follow the [code of conduct](CODE_OF_CONDUCT.md).

## Development setup

You need Docker, `make` and [ShellCheck](https://www.shellcheck.net).

1. Fork and clone the repository
2. Create a branch from `master`
3. Check the shell scripts: `make lint`
4. Build the image and the sample app: `make test` for .NET 11, `make test DOTNET=10` for .NET 10

The .NET 10 image is `linux/amd64` only. On an arm64 Mac, Docker Desktop emulates it, which makes `make test DOTNET=10` take 30 minutes or more.

## Update the versions

Microsoft releases the patches of all .NET versions on the same day. Update both versions together:

1. Set `DOTNET_SDK_VERSION` of each `dotnetXX` stage in the [Dockerfile](../Dockerfile) to the newest SDK of `curl -s https://builds.dotnet.microsoft.com/dotnet/release-metadata/<major>.0/releases.json | jq -r '.releases[0].sdk.version'`.
2. Set `DOTNET_SDK_CHECKSUM_AMD64` and `DOTNET_SDK_CHECKSUM_ARM64` to the `hash` values of the `linux-x64` and `linux-arm64` `.tar.gz` files in the same JSON.
3. Set `MAUI_WORKLOAD_VERSION` to the first entry of `dotnet workload search version` in the new image.
4. Run `make test` and `make test DOTNET=10`.
5. Update the versions in `README.md` and `CHANGELOG.md`.

For a new .NET major version, add a stage, add it to `release` in the [Makefile](../Makefile), and move `latest` and the default `DOTNET_MAJOR` to it.

## Pull requests

- Discuss larger changes in an issue first
- Add your change to `CHANGELOG.md` under `[Unreleased]`
- The shell scripts have to pass `make lint`
- The image has to build and pass `make test` for every .NET version

## Release

Maintainers push a Git tag with the SDK version of the newest .NET version, for example `11.0.101`. The release workflow stops if the tag doesn't match the Dockerfile. It builds each architecture on its own runner, without emulation, and publishes both .NET versions to Docker Hub, with the tags `latest`, `11`, `11.0.101`, `10` and `10.0.405`.
