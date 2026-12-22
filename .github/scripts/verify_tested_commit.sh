#!/usr/bin/env bash
# 빌드 대상(HEAD)이 게이트가 시험한 커밋과 같은 코드인지 확인 (#448)
# 허용하는 차이: 버전·릴리즈 문서 커밋 (pubspec.yaml 은 version 줄만)
set -euo pipefail

tested_sha="$1"
changed_files=$(git diff --name-only "$tested_sha" HEAD |
  grep -Ev '^(version\.yml|pubspec\.yaml|README[^/]*\.md|CHANGELOG\.(md|json)|docs/)' || true)
pubspec_changes=$(git diff "$tested_sha" HEAD -- pubspec.yaml |
  grep -E '^[+-][^+-]' | grep -Ev '^[+-]version:' || true)

if [ -n "$changed_files" ] || [ -n "$pubspec_changes" ]; then
  echo "::error title=untested code::HEAD $(git rev-parse --short HEAD) differs from tested commit ${tested_sha:0:7}. The newer push runs its own gate."
  printf '%s\n' "$changed_files" "$pubspec_changes"
  exit 1
fi
echo "build target matches tested commit ${tested_sha:0:7}"
