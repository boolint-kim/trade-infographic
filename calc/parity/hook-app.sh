#!/bin/bash
# 계산기 앱 레포의 pre-commit 이 부르는 본체 — 계산 파일이 커밋에 들어 있으면 그 앱의 패리티를 돌리고, 어긋나면 커밋을 막는다
# 사용: hook-app.sh <섹션> <경로 정규식(확장)>   (앱 레포 안에서 실행된다. 설치는 install-hooks.sh)
# ⚠️ 대조하는 것은 스테이징된 내용이 아니라 작업 폴더의 파일이다(run.sh 가 파일을 그대로 컴파일한다)
set -u
SECTION="$1"
PATTERN="$2"

CHANGED=$(git diff --cached --name-only | grep -E "$PATTERN" || true)
[ -z "$CHANGED" ] && exit 0

RUN="${CALC_PARITY_RUN:-$(cd "$(dirname "$0")" && pwd)/run.sh}"
echo "계산 파일이 바뀌었다 — 웹 계산 모듈(trade-infographic calc/)과 패리티 대조:"
echo "$CHANGED" | sed 's/^/  /'
if "$RUN" "$SECTION"; then
  exit 0
fi
echo "" >&2
echo "⛔ 패리티 불일치 — 커밋을 막았다." >&2
echo "   ~/server/trade-infographic/calc/ 의 같은 계산을 맞춘 뒤 다시 커밋한다(확인: calc/parity/run.sh $SECTION)." >&2
exit 1
