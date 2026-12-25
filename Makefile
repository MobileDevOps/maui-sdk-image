IMAGE := mobiledevops/maui-sdk-image
CHROME ?= /Applications/Google Chrome.app/Contents/MacOS/Google Chrome

# .NET version for build, test and run: make test DOTNET=10
DOTNET ?= 11

# SDK version of a .NET major version, from the Dockerfile
sdk_version = $(shell awk '/ AS dotnet$(1)$$/ { f = 1 } f && /DOTNET_SDK_VERSION=/ { gsub(/.*="|"/, ""); print; exit }' Dockerfile)

platform_flag_11 :=
# .NET 10 for Android has native build tools for x86_64 only
platform_flag_10 := --platform linux/amd64
DIGESTS ?= digests

# The Git tag of a release has to be the .NET 11 SDK version
release-check:
	@test "$(IMAGE_TAG)" = "$(call sdk_version,11)" || \
		{ echo "The Git tag $(IMAGE_TAG) has to be the .NET 11 SDK version $(call sdk_version,11)"; exit 1; }

# The release workflow builds each architecture of .NET 11 on its own runner, without
# emulation, and pushes it by digest. release-11-manifest tags the combined image.
release-11-digest: release-check
	docker buildx build --build-arg DOTNET_MAJOR=11 --metadata-file metadata.json \
		--output type=image,name=$(IMAGE),push-by-digest=true,name-canonical=true,push=true .
	mkdir -p $(DIGESTS)
	jq -r '."containerimage.digest"' metadata.json > "$(DIGESTS)/$$(uname -m)"

release-11-manifest: release-check
	docker buildx imagetools create -t $(IMAGE):latest -t $(IMAGE):11 -t $(IMAGE):$(call sdk_version,11) \
		$$(sed 's|^|$(IMAGE)@|' $(DIGESTS)/*)

release-10: release-check
	docker buildx build --platform linux/amd64 --build-arg DOTNET_MAJOR=10 \
		-t $(IMAGE):10 -t $(IMAGE):$(call sdk_version,10) --push .

build:
	docker build $(platform_flag_$(DOTNET)) --load --build-arg DOTNET_MAJOR=$(DOTNET) -t $(IMAGE):$(DOTNET) .

lint:
	shellcheck bin/maui-build test/run.sh

test: build
	docker run --rm $(platform_flag_$(DOTNET)) -v "$(CURDIR)/test:/src:ro" $(IMAGE):$(DOTNET) bash /src/run.sh

run:
	docker run -it --rm $(platform_flag_$(DOTNET)) $(IMAGE):$(DOTNET) /bin/bash

social-preview:
	"$(CHROME)" --headless=new --hide-scrollbars --window-size=1280,640 --virtual-time-budget=5000 \
		--screenshot="$(CURDIR)/docs/images/social-preview.png" "file://$(CURDIR)/docs/images/social-preview.html"

.PHONY: release-check release-11-digest release-11-manifest release-10 build lint test run social-preview
