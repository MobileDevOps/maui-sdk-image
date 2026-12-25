#!/bin/bash
# Runs inside the image: checks the tools, creates a new .NET MAUI app and builds it with
# maui-build.
set -euo pipefail

uname -m
java -version
dotnet --info
dotnet --version | grep -x "$DOTNET_SDK_VERSION"
dotnet workload list | tee /tmp/workloads.txt
grep -q "maui-android" /tmp/workloads.txt
grep -q "Workload version: $MAUI_WORKLOAD_VERSION" /tmp/workloads.txt

major="${DOTNET_SDK_VERSION%%.*}"
tfm="net$major.0-android"

# A new MAUI app, the same way as in the README
cd "$HOME/app"
dotnet new maui --name Sample 2>&1 | tee /tmp/new.log
cd Sample
maui-build 2>&1 | tee /tmp/build.log
# The first run in a new HOME must not check and list all workload packs
if grep -q "installation record" /tmp/new.log /tmp/build.log; then
  echo "The first dotnet command in a new HOME checked the workloads" >&2
  exit 1
fi
out="bin/Release/$tfm/publish"
test -s "$out/com.companyname.sample-Signed.apk"
test -s "$out/com.companyname.sample-Signed.aab"

# The APK has to be signed and contain the app and the .NET runtime
apksigner="$(find "$ANDROID_HOME/build-tools" -name apksigner | sort -V | tail -1)"
"$apksigner" verify "$out/com.companyname.sample-Signed.apk"
unzip -l "$out/com.companyname.sample-Signed.apk" > /tmp/apk.txt
grep -q "classes.dex" /tmp/apk.txt
grep -qE "lib/arm64-v8a/.*(Sample|assemblies|libmonodroid|libassembly)" /tmp/apk.txt

# Release build signed with an own keystore, the same way as in the README
keytool -genkeypair -noprompt -keystore /tmp/release.keystore -alias upload -keyalg RSA -keysize 2048 \
  -validity 1 -dname "CN=maui-sdk-image test" -storepass test-store-pass -keypass test-store-pass
KEYSTORE_PASSWORD=test-store-pass KEY_PASSWORD=test-store-pass maui-build --format apk --output /tmp/signed -- \
  -p:AndroidKeyStore=true \
  -p:AndroidSigningKeyStore=/tmp/release.keystore \
  -p:AndroidSigningKeyAlias=upload \
  -p:AndroidSigningStorePass=env:KEYSTORE_PASSWORD \
  -p:AndroidSigningKeyPass=env:KEY_PASSWORD
"$apksigner" verify --print-certs /tmp/signed/com.companyname.sample-Signed.apk | grep "CN=maui-sdk-image test"

# Both formats as one option, in a new output folder of a clean build
rm -r bin obj
maui-build --format "apk;aab" --output /tmp/both
test -s /tmp/both/com.companyname.sample-Signed.apk
test -s /tmp/both/com.companyname.sample-Signed.aab

# Debug build as APK only, from the parent folder with the path of the project
cd "$HOME/app"
maui-build --debug --format apk Sample/Sample.csproj
test -s "Sample/bin/Debug/$tfm/publish/com.companyname.sample-Signed.apk"
if ls Sample/bin/Debug/"$tfm"/publish/*.aab > /dev/null 2>&1; then
  echo "maui-build --format apk created an .aab file" >&2
  exit 1
fi

# Wrong input has to fail with a clear message
mkdir -p /tmp/empty /tmp/old
cd /tmp/empty
if maui-build > /tmp/wrong.log 2>&1; then
  echo "maui-build accepted a folder without project" >&2
  exit 1
fi
grep "No .NET MAUI project" /tmp/wrong.log

cd /tmp/old
printf '<Project Sdk="Microsoft.NET.Sdk">\n<PropertyGroup><TargetFrameworks>net8.0-android</TargetFrameworks></PropertyGroup>\n</Project>\n' > Old.csproj
if maui-build > /tmp/wrong.log 2>&1; then
  echo "maui-build accepted a project for another .NET version" >&2
  exit 1
fi
grep "has no target framework $tfm" /tmp/wrong.log
echo "Sample app built successfully"
