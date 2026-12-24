#!/usr/bin/env bash
# 每日主流程测试(公司准则第十七节)。cron 18:00 调用,不启动 Agent。
# 用法: daily-main-flow.sh [--force] [产品...]   默认测所有已登记的产品;--force 忽略"当天有提交"检查
# 流程: 当天(本地 00:00 起)主分支没有新提交 -> 安静退出;有 -> 依次跑各侧测试命令,
#       结果追加到产品 evidence/digest.md,失败时写 needs-owner.log。只读代码仓(不 checkout、不提交)。
# 登记新产品:在下面 run_product 里加一段,并把命令同步写进产品 AGENTS.md。
set -uo pipefail
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
# shellcheck disable=SC1091
. "$REPO_ROOT/scripts/cron/guardrails.sh"
gr_init
STATE_DIR="$GR_STATE_DIR"
LOG_DIR="$GR_LOG_DIR"
LOG="$LOG_DIR/main-flow-$(date +%F).log"
FORCE=0; [ "${1:-}" = "--force" ] && { FORCE=1; shift; }
log() { printf '%s %s\n' "$(date '+%F %T')" "$*" >>"$LOG"; }

# 护栏 1:防重叠——上一场主流程还没跑完就跳过本场(与 run-task.sh 同一套 flock)
if ! gr_lock main-flow; then
  log "skip: previous main-flow still active"
  exit 0
fi
# 护栏 2:全局并发上限——含所有 cron 任务,默认最多 3 个同时在跑
if ! gr_slot main-flow "${MAIN_FLOW_MAX_CONCURRENT:-3}"; then
  log "skip: global concurrency limit reached ($(find "$GR_SLOT_DIR" -maxdepth 1 -type f | wc -l) active)"
  exit 0
fi
trap gr_release_slot EXIT
# 护栏 3:每日预算——同一天启动次数上限(默认 4 次),防止 force 重跑无限放大
if ! gr_budget main-flow "${MAIN_FLOW_MAX_PER_DAY:-4}"; then
  log "skip: daily budget reached ($(cat "$GR_BUDGET_DIR/main-flow.$(date +%F)" 2>/dev/null) runs today)"
  exit 0
fi
# 护栏 4:休眠补跑提示——距上次启动超时则记一条,提示可能漏跑了某天
gr_catchup_note main-flow "${MAIN_FLOW_EXPECTED_HOURS:-26}" log
# 护栏 5:单侧超时已内建(run_side 的 timeout 40m);全局硬上限由 MAIN_FLOW_TIMEOUT 控制(见文末收尾)。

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

# 护栏 5:全局硬超时——任何一侧卡死超过上限时,整场终止并写 needs-owner(默认 90m)。
# 用后台计时器实现,子进程随脚本退出被回收。
# 9>&-:不继承 flock 的 fd 9。否则脚本退出后这个 sleep 仍持锁,
# 下一场(含当天 18:00 定时跑完后的补跑)会被"previous main-flow still active"挡住。
GLOBAL_TIMEOUT="${MAIN_FLOW_TIMEOUT:-5400}"
(
  sleep "$GLOBAL_TIMEOUT"
  printf '%s main-flow 全局超时(%ss),整场终止,可能有侧未跑完\n' "$(date '+%F %T')" "$GLOBAL_TIMEOUT" >>"$LOG"
  printf '%s main-flow 全局超时(%ss),请人工检查\n' "$(date '+%F %T')" "$GLOBAL_TIMEOUT" >>"$STATE_DIR/needs-owner.log"
  pkill -P $$ 2>/dev/null || true
  kill $$ 2>/dev/null || true
) 9>&- &
WATCHDOG=$!
# 收尾要连 watchdog 的子进程一起收:kill $WATCHDOG 只杀子 shell,
# 它 fork 出来的 sleep 会变成孤儿继续占着全局超时计时。
gr_kill_watchdog() {
  [ -n "${WATCHDOG:-}" ] || return 0
  pkill -P "$WATCHDOG" 2>/dev/null || true
  kill "$WATCHDOG" 2>/dev/null || true
}
trap 'gr_release_slot; gr_kill_watchdog' EXIT

export JAVA_HOME="${JAVA_HOME:-/home/whole/data/tools/jdk21}"
export ANDROID_HOME="${ANDROID_HOME:-/home/whole/Android/Sdk}"; export ANDROID_SDK_ROOT="$ANDROID_HOME"
WANT=" ${*:-weband skytv} "
# Weband:固件侧与 App 侧各自独立(公司准则第九节),一侧失败不影响另一侧。无硬件部分;上板另行手动。
if [[ "$WANT" == *" weband "* ]]; then
  run_product weband /home/whole/data/reawork/weband main \
    firmware app/test/host "make clean check" \
    app mobile "./gradlew --offline --no-build-cache cleanJvmTest cleanTestDebugUnitTest :shared:jvmTest :androidApp:testDebugUnitTest -q"
fi
# SkyTV:电视端主机端单测(公司准则第十七节的固定命令,已写进产品 AGENTS.md)。
# 只需主机,不依赖真板;真机部分按第四节另行手动触发。
# tv/ 目录随 feature/tv-m1-core 合并回 main 才出现在 main 工作树上,合并前安静跳过。
if [[ "$WANT" == *" skytv "* ]]; then
  if [ -d /home/whole/data/src/skytv/tv ]; then
    run_product skytv /home/whole/data/src/skytv main \
      tv tv "./gradlew --no-daemon :core:test :app:testDebugUnitTest"
  else
    log "skytv: main 工作树上没有 tv/ 目录(分支未合并),跳过"
  fi
fi
# OpenCompare 只作参考模板,不运营,不登记。
exit 0
