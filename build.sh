#!/bin/bash

set -e

export DOCKER_BUILDKIT=1

BUILD_DIR=/build
FONT_NAME=${FONT_NAME:-Tasevka}
# FONT_NAME names the combined ZIP; FONT_NAMES selects the build plans inside it.
FONT_NAMES=${FONT_NAMES:-$FONT_NAME}
read -r -a PLAN_NAMES <<< "$FONT_NAMES"
BUILD_TARGETS=()
for plan in "${PLAN_NAMES[@]}"; do
    if [[ ! "$plan" =~ ^[A-Za-z][A-Za-z0-9_-]*$ ]]; then
        echo "Invalid build plan name: $plan" >&2
        exit 1
    fi
    BUILD_TARGETS+=("ttf::$plan")
done
if [ "${#BUILD_TARGETS[@]}" -eq 0 ]; then
    echo "At least one build plan is required" >&2
    exit 1
fi
BUILD_PLAN=${BUILD_PLAN:-private-build-plans.toml}
OUTPUT_DIR=$(pwd)/_output
IMAGE=${IMAGE:-ghcr.io/tavlarides/custom-iosevka-nerd-font}
IMAGE_REF=${IMAGE_REF:-}
VERDA_CACHE=${VERDA_CACHE:-}

rm -rf "$OUTPUT_DIR"
mkdir -p "$OUTPUT_DIR"

if [ -z "$IMAGE_REF" ]; then
    VERSION=$(cat VERSION | tr -d '[:space:]')
    IMAGE_REF="${IMAGE}:${VERSION}"

    if docker pull "$IMAGE_REF" 2>/dev/null; then
        echo "Using pre-built image: $IMAGE_REF"
    else
        echo "Image $IMAGE_REF not found, building locally..."
        docker buildx build \
            --load \
            --iidfile "$OUTPUT_DIR"/iddfile \
            .
        IMAGE_REF=$(cat "$OUTPUT_DIR"/iddfile)
    fi
else
    echo "Using provided image: $IMAGE_REF"
fi

echo "Building fonts '$FONT_NAMES' using plan '$BUILD_PLAN' ..."

CACHE_MOUNT=()
if [ -n "$VERDA_CACHE" ]; then
    if command -v sha256sum >/dev/null 2>&1; then
        PLAN_HASH=$(sha256sum < "$BUILD_PLAN")
    else
        PLAN_HASH=$(shasum -a 256 < "$BUILD_PLAN")
    fi
    PLAN_HASH=${PLAN_HASH%% *}
    # Outputs from a different plan can contain weights or slants now removed.
    DIST_CACHE="$VERDA_CACHE/dist-$PLAN_HASH"
    mkdir -p "$VERDA_CACHE/build" "$DIST_CACHE"
    VERDA_CACHE=$(cd "$VERDA_CACHE" && pwd)
    DIST_CACHE=$(cd "$DIST_CACHE" && pwd)
    echo "Using verda cache: $VERDA_CACHE"
    CACHE_MOUNT=(
        -v "$VERDA_CACHE/build":${BUILD_DIR}/iosevka/.build
        -v "$DIST_CACHE":${BUILD_DIR}/iosevka/dist
    )
fi

TTY_ARGS=()
if [ -t 1 ]; then
    TTY_ARGS=(-t)
fi

docker run --rm "${TTY_ARGS[@]}" \
    -e FONT_NAME="$FONT_NAME" \
    -e FONT_NAMES="$FONT_NAMES" \
    -e PATCH_JOBS \
    -v "$OUTPUT_DIR":/output \
    -v "$(pwd)/$BUILD_PLAN":${BUILD_DIR}/iosevka/private-build-plans.toml:ro \
    "${CACHE_MOUNT[@]}" \
    "$IMAGE_REF" -c "\
        cd ${BUILD_DIR}/iosevka && \
        if [ ! -f .build/.verda-build-journal ] && [ -d .build-seed ]; then \
            mkdir -p .build && cp -a .build-seed/. .build/; \
        fi && \
        time bun run build -- ${BUILD_TARGETS[*]} && \
        cd ${BUILD_DIR} && \
        time python3 nerd-patcher.py"
