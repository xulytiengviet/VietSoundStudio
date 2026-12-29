#!/usr/bin/env bash
# Run only against the tested main commit. Never replace existing release assets.
set -euo pipefail
[[ "$GITHUB_REPOSITORY" == xulytiengviet/VietSoundStudio && "$GITHUB_REF" == refs/heads/main ]]
tag=vss-0.1.0-beta.1
remote="https://github.com/$GITHUB_REPOSITORY/releases/download/$tag"
cp desktop/BETA.md notes.md
printf '\n[Nhật ký kiểm thử và quét tệp](%s/%s/actions/runs/%s)\n' "$GITHUB_SERVER_URL" "$GITHUB_REPOSITORY" "$GITHUB_RUN_ID" >> notes.md
cd verified
for arch in x64 x86; do
    exe="VSS-0.1.0-beta.1-$arch-Setup.exe"
    report="scan-$arch.txt"
    test -s "$exe"
    sha=$(sha256sum "$exe" | cut -d' ' -f1)
    grep -Fxi "SHA256 $sha  $exe" <(tr -d '\r' < "$report")
    grep -Fx 'Infected files: 0' <(tr -d '\r' < "$report")
    grep -F "Windows Server 2022 ($arch) - install, offline WAV, cancellation, UI and uninstall passed." "$report"
done
sha256sum VSS-0.1.0-beta.1-{x64,x86}-Setup.exe > SHA256SUMS.txt
sha256sum --check SHA256SUMS.txt
[[ "$(gh api "repos/$GITHUB_REPOSITORY/commits/main" --jq .sha)" == "$GITHUB_SHA" ]]
assets=(VSS-0.1.0-beta.1-{x64,x86}-Setup.exe scan-x64.txt scan-x86.txt SHA256SUMS.txt)
gh release create "$tag" --repo "$GITHUB_REPOSITORY" --prerelease --target "$GITHUB_SHA" \
    --title 'VietSoundStudio 0.1.0 Beta 1 • Windows x64 / x86 • Chưa ký' \
    --notes-file ../notes.md "${assets[@]}"
mkdir check
cd check
for name in "${assets[@]}"; do
    curl -fLsS --retry 5 --retry-all-errors "$remote/$name" -o "$name"
    cmp "../$name" "$name"
done
sha256sum --check SHA256SUMS.txt
