#!/bin/bash
# trade-infographic 의 pre-push 가 부르는 본체 — 밀어 올리는 커밋에 calc/ 변경이 있으면 패리티 전체를 돌리고, 어긋나면 push 를 막는다
# (push = 운영 배포. 매일 도는 데이터 갱신 push 는 calc/ 를 안 건드리므로 그냥 지나간다. 설치는 install-hooks.sh)
set -u
ZERO=0000000000000000000000000000000000000000
NEED=0
while read -r LREF LSHA RREF RSHA; do
  [ "$LSHA" = "$ZERO" ] && continue                 # 브랜치 삭제
  if [ "$RSHA" = "$ZERO" ]; then
    NEED=1                                          # 새 브랜치 — 비교 기준이 없으니 돌린다
  else
    git diff --quiet "$RSHA" "$LSHA" -- calc/ 2>/dev/null || NEED=1
  fi
done
[ "$NEED" = 0 ] && exit 0

RUN="${CALC_PARITY_RUN:-$(cd "$(dirname "$0")" && pwd)/run.sh}"
echo "calc/ 가 바뀌었다 — 계산기 앱(Android 정본)과 패리티 대조:"
if "$RUN"; then
  exit 0
fi
echo "" >&2
echo "⛔ 패리티 불일치 — push 를 막았다. 앱 쪽 계산과 calc/ 를 맞춘 뒤 다시 push 한다." >&2
exit 1
