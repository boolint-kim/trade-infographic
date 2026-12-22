#!/bin/bash
# 패리티 훅 설치 — 계산을 고칠 때 run.sh 가 반드시 걸리게 한다 (2026-12-22)
#   계산기 앱 4개  pre-commit : 계산 파일이 커밋에 들어 있으면 그 앱 섹션을 대조, 어긋나면 커밋 차단
#   이 레포        pre-push   : calc/ 가 바뀐 push 면 전체 대조, 어긋나면 push 차단
# 사용: calc/parity/install-hooks.sh   (여러 번 돌려도 된다. 훅은 .git/hooks 에 있어 커밋되지 않으니 맥을 바꾸면 다시 돌린다)
# 훅은 한 줄짜리 껍데기고 본체는 이 폴더의 hook-app.sh · hook-push.sh 다 — 동작을 고칠 땐 본체를 고친다
# 우리가 만들지 않은 훅이 이미 있으면 덮어쓰지 않고 알린다. 급할 때 건너뛰기: git commit --no-verify / git push --no-verify
set -euo pipefail
DIR="$(cd "$(dirname "$0")" && pwd)"
REPO="$(cd "$DIR/../.." && pwd)"
MARK="calc-parity-hook"
APPS=~/AndroidStudioProjects
RC=0

# install <레포> <훅 이름> <실행 줄>
install() {
  local repo="$1" name="$2" line="$3" hook
  if [ ! -d "$repo/.git" ]; then
    echo "건너뜀  $repo (레포 없음)"; return
  fi
  hook="$repo/.git/hooks/$name"
  if [ -e "$hook" ] && ! grep -q "$MARK" "$hook"; then
    echo "⚠️ 남의 훅이 있다 — 덮어쓰지 않음: $hook"; RC=1; return
  fi
  mkdir -p "$repo/.git/hooks"
  cat > "$hook" <<EOF
#!/bin/bash
# $MARK — $DIR/install-hooks.sh 가 만든 파일. 직접 고치지 말 것
H="$DIR/${line%% *}"
if [ ! -x "\$H" ]; then
  echo "⚠️ 패리티 훅 본체가 없다(\$H) — 대조 없이 지나간다" >&2
  exit 0
fi
exec "$DIR/"$line
EOF
  chmod +x "$hook"
  echo "설치    $hook"
}

J=app/src/main/java/com/boolint
install "$APPS/RealEstateCal" pre-commit "hook-app.sh brokerage '^$J/realestatecal/(helper/CalHelper|vo/FeeRateitemVo|vo/MessageVo)\\.java\$'"
install "$APPS/AcqTax"        pre-commit "hook-app.sh acqtax '^$J/acqtax/(Utils|vo/AcqTaxVo)\\.java\$'"
install "$APPS/JunseWolse"    pre-commit "hook-app.sh junsewolse '^$J/junsewolse/Utils\\.java\$'"
install "$APPS/GiftTax"       pre-commit "hook-app.sh gifttax '^$J/gifttax/(Utils\\.java\$|taxutil/)'"
install "$REPO"               pre-push   "hook-push.sh"

chmod +x "$DIR/run.sh" "$DIR/hook-app.sh" "$DIR/hook-push.sh"
exit $RC
