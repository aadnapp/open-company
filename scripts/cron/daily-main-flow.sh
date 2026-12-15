#!/usr/bin/env bash
# 每日主流程测试(公司准则第十七节)。cron 18:00 调用,不启动 Agent。
# 用法: daily-main-flow.sh [--force] [产品...]   默认测所有已登记的产品;--force 忽略"当天有提交"检查
# 流程: 当天(本地 00:00 起)主分支没有新提交 -> 安静退出;有 -> 依次跑各侧测试命令,
#       结果追加到产品 evidence/digest.md,失败时写 needs-owner.log。只读代码仓(不 checkout、不提交)。
# 登记新产品:在下面 run_product 里加一段,并把命令同步写进产品 AGENTS.md。
set -uo pipefail
STATE_DIR="${OPEN_COMPANY_STATE_DIR:-$HOME/.local/state/open-company}"
LOG_DIR="$STATE_DIR/logs"; mkdir -p "$LOG_DIR"
LOG="$LOG_DIR/main-flow-$(date +%F).log"
FORCE=0; [ "${1:-}" = "--force" ] && { FORCE=1; shift; }
log() { printf '%s %s\n' "$(date '+%F %T')" "$*" >>"$LOG"; }

# run_side <产品> <侧名> <目录> <命令...>  成功返回 0;日志写 $RUN_DIR/<侧名>.log
run_side() {
  local side="$2" dir="$3"; shift 3
  ( cd "$dir" && timeout 40m "$@" ) </dev/null >"$RUN_DIR/$side.log" 2>&1
}

run_product() {
  local name="$1" repo="$2" branch="$3"; shift 3
  [ -d "$repo/.git" ] || [ -f "$repo/.git" ] || { log "$name: repo not found: $repo"; return 0; }
  local n; n="$(git -C "$repo" rev-list --count --since=midnight "$branch" 2>/dev/null || echo 0)"
  if [ "$FORCE" -ne 1 ] && [ "$n" -eq 0 ]; then log "$name: 今天 $branch 没有新提交,跳过"; return 0; fi
  local head; head="$(git -C "$repo" rev-parse --short "$branch")"
  RUN_DIR="$STATE_DIR/main-flow/$name/$(date +%F)"; mkdir -p "$RUN_DIR"   # 原始日志放持久目录,不放 /tmp,也不在产品 evidence/ 根下散放
  local result="" fail=0 detail=""
  while [ $# -gt 0 ]; do
    local side="$1" dir="$2" cmd="$3"; shift 3
    local t0=$SECONDS
    # shellcheck disable=SC2086
    if run_side "$name" "$side" "$repo/$dir" bash -c "$cmd"; then
      result="$result $side=通过($((SECONDS-t0))s)"
    else
      fail=1; result="$result $side=失败"; detail="$detail $RUN_DIR/$side.log"
    fi
  done
  local verdict="通过"; [ "$fail" -eq 1 ] && verdict="失败"
  printf -- '- 主流程测试(定时 18:00,%s,提交 %s,当天新提交 %s 个):%s;%s。日志 %s\n' \
    "$(date '+%F %H:%M')" "$head" "$n" "$verdict" "${result# }" "$RUN_DIR" >>"$repo/evidence/digest.md"
  log "$name: $verdict $result (head $head)"
  if [ "$fail" -eq 1 ]; then
    printf '%s main-flow %s 主流程测试失败,日志:%s\n' "$(date '+%F %T')" "$name" "${detail# }" >>"$STATE_DIR/needs-owner.log"
  fi
}

export JAVA_HOME="${JAVA_HOME:-/home/whole/data/tools/jdk21}"
export ANDROID_HOME="${ANDROID_HOME:-/home/whole/Android/Sdk}"; export ANDROID_SDK_ROOT="$ANDROID_HOME"
WANT=" ${*:-weband} "
# Weband:固件侧与 App 侧各自独立(公司准则第九节),一侧失败不影响另一侧。无硬件部分;上板另行手动。
if [[ "$WANT" == *" weband "* ]]; then
  run_product weband /home/whole/data/reawork/weband main \
    firmware app/test/host "make clean check" \
    app mobile "./gradlew --offline --no-build-cache cleanJvmTest cleanTestDebugUnitTest :shared:jvmTest :androidApp:testDebugUnitTest -q"
fi
# OpenCompare 只作参考模板,不运营,不登记。
exit 0
