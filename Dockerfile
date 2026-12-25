# .NET version of the image: 11 (default, amd64 and arm64) or 10 (amd64 only)
ARG DOTNET_MAJOR=11

# The base image contains the Android SDK with the platforms 36, 36.1, 37.0 and 37.2, the
# build tools 36.1.0 and 37.0.0, and the JDKs 21 and 25
FROM mobiledevops/android-sdk-image:37.0.0 AS base

LABEL maintainer="messeb"
LABEL org.opencontainers.image.source="https://github.com/MobileDevOps/maui-sdk-image"

ENV DOTNET_ROOT="/usr/share/dotnet"
ENV PATH="$DOTNET_ROOT:$PATH"
# No welcome text, no telemetry, no workload check and no update notices in CI logs. Set
# DOTNET_CLI_TELEMETRY_OPTOUT=0 in your CI to send telemetry to Microsoft.
ENV DOTNET_NOLOGO="1"
ENV DOTNET_CLI_TELEMETRY_OPTOUT="1"
ENV DOTNET_SKIP_FIRST_TIME_EXPERIENCE="1"
ENV DOTNET_CLI_WORKLOAD_UPDATE_NOTIFY_DISABLE="1"
ENV DOTNET_SKIP_WORKLOAD_INTEGRITY_CHECK="1"
ENV NUGET_XMLDOC_MODE="skip"

# JDK 21 for .NET for Android. JDK 25 of the base image stays in /usr/lib/jvm/default-jdk.
ENV JAVA_HOME="/usr/lib/jvm/jdk-21"

# ICU for the globalization support of .NET
RUN apt-get -qq update \
    && apt-get -qqy --no-install-recommends install libicu78 > /dev/null \
    && rm -rf /var/lib/apt/lists/* /tmp/* /var/tmp/*

# https://dotnet.microsoft.com/download/dotnet/11.0
# Workload sets: dotnet workload search version
FROM base AS dotnet11
ENV DOTNET_SDK_VERSION="11.0.101"
ENV DOTNET_SDK_CHECKSUM_AMD64="295c0ef8402bc44557afca3ec502aae5cff0fd3b0311e3aa617b15b04d5346bec039012c109fc27f116ab4db2b96f3af0846d72b38dfc5fd7d1aa2c0fc2d6c06"
ENV DOTNET_SDK_CHECKSUM_ARM64="cb8d2352cd729ecfdbf77df0f4fcd35304913bf4a6ad446c07a83b88190a51ec95a643372deca51e5d5ae24a7e539f347daefb7f8b3a20daf7c84d7d6847de7e"
ENV MAUI_WORKLOAD_VERSION="11.0.101.2"

# https://dotnet.microsoft.com/download/dotnet/10.0
# .NET 10 for Android contains native build tools for x86_64 only, so this image is amd64 only
FROM base AS dotnet10
ENV DOTNET_SDK_VERSION="10.0.405"
ENV DOTNET_SDK_CHECKSUM_AMD64="04194d97c08e371b9a91fa0617ad23dc6b228d3f7c776201c01af1433d569f95f3f30c88c6617c3bbc70f54eb8b4c4333a8b02bdb3ec80fb684dce54e2a37da5"
ENV DOTNET_SDK_CHECKSUM_ARM64=""
ENV MAUI_WORKLOAD_VERSION="10.0.405.2"

FROM dotnet${DOTNET_MAJOR}

# Install the .NET SDK. Python extracts the archive, because GNU tar of Ubuntu 26.04 fails
# when Docker Desktop on arm64 emulates x86_64.
RUN case "$(dpkg --print-architecture)" in \
    amd64) DOTNET_ARCH="x64"; DOTNET_SDK_CHECKSUM="$DOTNET_SDK_CHECKSUM_AMD64" ;; \
    arm64) DOTNET_ARCH="arm64"; DOTNET_SDK_CHECKSUM="$DOTNET_SDK_CHECKSUM_ARM64" ;; \
    *) DOTNET_SDK_CHECKSUM="" ;; \
    esac \
    && if [ -z "$DOTNET_SDK_CHECKSUM" ]; then echo "The .NET $DOTNET_SDK_VERSION image doesn't support $(dpkg --print-architecture)"; exit 1; fi \
    && curl -fsSL "https://builds.dotnet.microsoft.com/dotnet/Sdk/$DOTNET_SDK_VERSION/dotnet-sdk-$DOTNET_SDK_VERSION-linux-$DOTNET_ARCH.tar.gz" > /tmp/dotnet.tar.gz \
    && echo "$DOTNET_SDK_CHECKSUM /tmp/dotnet.tar.gz" | sha512sum -c \
    && mkdir -p "$DOTNET_ROOT" \
    && python3 -c 'import sys, tarfile; tarfile.open(sys.argv[1]).extractall(sys.argv[2], filter="tar")' /tmp/dotnet.tar.gz "$DOTNET_ROOT" \
    && rm /tmp/dotnet.tar.gz \
    && dotnet --version

# Install the MAUI workload for Android. iOS, Mac Catalyst and Windows apps can't be built
# on Linux.
RUN dotnet workload install maui-android --version "$MAUI_WORKLOAD_VERSION" \
    && dotnet workload list \
    && rm -rf /tmp/* "$HOME/.nuget" "$HOME/.dotnet" "$HOME/.local/share/NuGet"

# Builds the Android app of the MAUI project, see maui-build --help
COPY --chmod=755 bin/maui-build /usr/local/bin/maui-build
