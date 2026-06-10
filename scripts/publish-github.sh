#!/usr/bin/env bash
set -euo pipefail

REPO="${REPO:-zamderax/ffvii-rebirth-corel-lod-fix}"
TAG="${TAG:-v0.1.0}"
ZIP="dist/ffvii-rebirth-corel-lod-fix-${TAG}.zip"
NOTES="docs/RELEASE_NOTES_${TAG}.md"

if ! command -v gh >/dev/null 2>&1; then
    echo "GitHub CLI is required: https://cli.github.com/" >&2
    exit 1
fi

if ! gh auth status >/dev/null 2>&1; then
    echo "Run gh auth login first." >&2
    exit 1
fi

if [[ ! -f "${ZIP}" ]]; then
    mkdir -p dist
    git archive --format=zip --prefix="ffvii-rebirth-corel-lod-fix-${TAG}/" -o "${ZIP}" "${TAG}"
fi

if ! gh repo view "${REPO}" >/dev/null 2>&1; then
    gh repo create "${REPO}" \
        --public \
        --source=. \
        --remote=origin \
        --description "FFVII Rebirth FFVIIHook LOD and streaming profile for reduced Corel pop-in." \
        --push
else
    git remote get-url origin >/dev/null 2>&1 || git remote add origin "https://github.com/${REPO}.git"
    git push -u origin main
fi

git push origin "${TAG}"

if gh release view "${TAG}" --repo "${REPO}" >/dev/null 2>&1; then
    gh release upload "${TAG}" "${ZIP}" --repo "${REPO}" --clobber
else
    gh release create "${TAG}" "${ZIP}" \
        --repo "${REPO}" \
        --title "${TAG}" \
        --notes-file "${NOTES}"
fi

echo "Published https://github.com/${REPO}/releases/tag/${TAG}"
