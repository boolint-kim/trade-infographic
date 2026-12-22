#!/bin/bash
# 계산 모듈 패리티 — 각 계산기 앱의 Android 정본 Java 파일을 그대로 컴파일해 calc/*.js 와 결과 double 비트를 비교한다
# 사용: calc/parity/run.sh [섹션…]   (JDK·node 필요, 창 안 뜸. 출력물은 $TMPDIR). 하나라도 어긋나면 종료코드 1
#   섹션을 안 주면 전부, 주면 그것만: brokerage · acqtax · junsewolse · gifttax (훅이 자기 앱 것만 돌릴 때 쓴다)
#   중개보수 ← RealEstateCal helper/CalHelper.java
#   취득세   ← AcqTax Utils.java (+ vo/AcqTaxVo.java). 금액 합계식은 HouseActivity.updateValue() 를 하네스가 같은 순서로 따라 한다
#   증여세   ← GiftTax taxutil 패키지 전체 + Utils.java (GiftTax iOS Tools/parity/run.sh 와 같은 방식). 취득세는 증여 분기만
#   전월세   ← JunseWolse Utils.java (calWolse·calJunse·calDeposits_*). RateConfig 는 Android 의존이라 대조 밖(식: 기준금리 + 가산)
# 수정할 때 자동으로 걸리게 하는 훅은 install-hooks.sh 가 깐다
set -euo pipefail
cd "$(dirname "$0")"
OUT="${TMPDIR:-/tmp}/calc-parity"
mkdir -p "$OUT"
RC=0

# 인자가 없으면 전부, 있으면 이름이 든 섹션만
want() {
  [ $# -eq 0 ] && return 0
  local name="$1"; shift
  [ ${#SECTIONS[@]} -eq 0 ] && return 0
  local s
  for s in "${SECTIONS[@]}"; do [ "$s" = "$name" ] && return 0; done
  return 1
}
SECTIONS=("$@")
for s in ${SECTIONS[@]+"${SECTIONS[@]}"}; do
  case "$s" in
    brokerage|acqtax|junsewolse|gifttax) ;;
    *) echo "모르는 섹션: $s (brokerage · acqtax · junsewolse · gifttax)" >&2; exit 2 ;;
  esac
done

if want brokerage; then
  echo "[중개보수]"
  SRC=~/AndroidStudioProjects/RealEstateCal/app/src/main/java/com/boolint/realestatecal
  javac -encoding UTF-8 -d "$OUT/brokerage" stub/com/boolint/realestatecal/Utils.java \
    "$SRC/helper/CalHelper.java" "$SRC/vo/FeeRateitemVo.java" "$SRC/vo/MessageVo.java" BrokerageParity.java
  java -Djava.awt.headless=true -cp "$OUT/brokerage" BrokerageParity > "$OUT/brokerage.tsv"
  node brokerage-parity.js < "$OUT/brokerage.tsv" || RC=1
fi

if want acqtax; then
  echo "[취득세]"
  SRC=~/AndroidStudioProjects/AcqTax/app/src/main/java/com/boolint/acqtax
  javac -encoding UTF-8 -d "$OUT/acqtax" "$SRC/Utils.java" "$SRC/vo/AcqTaxVo.java" AcqTaxParity.java
  java -Djava.awt.headless=true -cp "$OUT/acqtax" AcqTaxParity > "$OUT/acqtax.tsv"
  node acqtax-parity.js < "$OUT/acqtax.tsv" || RC=1
fi

if want junsewolse; then
  echo "[전월세 전환]"
  SRC=~/AndroidStudioProjects/JunseWolse/app/src/main/java/com/boolint/junsewolse
  javac -encoding UTF-8 -d "$OUT/junsewolse" "$SRC/Utils.java" JunseWolseParity.java
  java -Djava.awt.headless=true -cp "$OUT/junsewolse" JunseWolseParity > "$OUT/junsewolse.tsv"
  node junsewolse-parity.js < "$OUT/junsewolse.tsv" || RC=1
fi

if want gifttax; then
  echo "[증여세]"
  SRC=~/AndroidStudioProjects/GiftTax/app/src/main/java/com/boolint/gifttax
  javac -encoding UTF-8 -nowarn -d "$OUT/gifttax" "$SRC/Utils.java" "$SRC"/taxutil/*.java "$SRC"/taxutil/compare/*.java GiftTaxParity.java
  java -Djava.awt.headless=true -cp "$OUT/gifttax" GiftTaxParity > "$OUT/gifttax.tsv"
  node gifttax-parity.js < "$OUT/gifttax.tsv" || RC=1
fi

exit $RC
