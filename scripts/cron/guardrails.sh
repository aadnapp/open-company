#!/usr/bin/env bash
# Open Company cron 护栏公共库(由 run-task.sh / daily-main-flow.sh source)。
# 提供:防重叠、全局并发上限、每日预算上限、超时包装、休眠补跑提示。
# 所有状态写在 $OPEN_COMPANY_STATE_DIR 下,不入库;任一护栏失败只跳过本场,不影响其它任务。
# 依赖: flock(util-linux)、timeout(coreutils)、find、date。缺依赖时按"不拦截"降级,记日志。

GR_STATE_DIR="${OPEN_COMPANY_STATE_DIR:-$HOME/.local/state/open-company}"
GR_LOG_DIR="$GR_STATE_DIR/logs"
GR_SLOT_DIR="$GR_STATE_DIR/.slots"
GR_BUDGET_DIR="$GR_STATE_DIR/.budget"
GR_LASTRUN_DIR="$GR_STATE_DIR/.last-run"
GR_SLOT_FILE=""

gr_init() {
  mkdir -p "$GR_STATE_DIR" "$GR_LOG_DIR" "$GR_SLOT_DIR" "$GR_BUDGET_DIR" "$GR_LASTRUN_DIR"
}

# gr_lock <name>  同一 name 不重叠运行(独占 fd 9)。拿到返回 0,已有实例返回 1。
# 约定:调用方在本进程内不再用 fd 9。
gr_lock() {
  local name="$1"
  command -v flock >/dev/null 2>&1 || return 0
  exec 9>"$GR_LOG_DIR/$name.lock"
  flock -n 9
}

# gr_slot <name> <max>  全局并发上限:所有任务合计最多 max 个同时运行(按槽位文件计数)。
# 陈旧槽位(>24h,进程被强杀的残留)先清理。拿到返回 0,超限返回 1。
gr_slot() {
  local name="$1" max="${2:-3}" slot used
  command -v find >/dev/null 2>&1 || return 0
  slot="$GR_SLOT_DIR/$name.$$.$RANDOM"
  find "$GR_SLOT_DIR" -maxdepth 1 -type f -mmin +1440 -delete 2>/dev/null || true
  used="$(find "$GR_SLOT_DIR" -maxdepth 1 -type f 2>/dev/null | wc -l)"
  used="${used//[[:space:]]/}"
  if [ "$used" -ge "$max" ]; then
    return 1
  fi
  : >"$slot"
  GR_SLOT_FILE="$slot"
  return 0
}

gr_release_slot() {
  [ -n "$GR_SLOT_FILE" ] && rm -f "$GR_SLOT_FILE"
  GR_SLOT_FILE=""
}

# gr_budget <name> <max-per-day>  当天该任务最多启动 max 次(按自然日计数,消耗在调用时)。
# 未超返回 0 并计数 +1;已超返回 1。用于限制盯盘/测试的频繁启动。
gr_budget() {
  local name="$1" max="${2:-6}" day counter n
  day="$(date +%F)"
  counter="$GR_BUDGET_DIR/$name.$day"
  n=0
  [ -f "$counter" ] && n="$(cat "$counter" 2>/dev/null || echo 0)"
  case "$n" in ''|*[!0-9]*) n=0 ;; esac
  if [ "$n" -ge "$max" ]; then
    return 1
  fi
  printf '%s\n' "$((n + 1))" >"$counter"
  return 0
}

# gr_timeout <duration> <command...>  超时包装。无 timeout 时直接执行。
gr_timeout() {
  if command -v timeout >/dev/null 2>&1; then
    timeout "$@"
  else
    local dur="$1"; shift
    "$@"
  fi
}

# gr_catchup_note <name> <expected-hours> <log-fn>  休眠补跑提示。
# 距上次成功启动超过 expected 小时,认为机器休眠错过了调度,通过 log-fn 记一条提示。
# 无论是否补跑,都把"本次启动时间"写回 marker。不重放任务(成本与副作用不可控),只提示。
gr_catchup_note() {
  local name="$1" expected="${2:-24}" logfn="$3" marker last now elapsed
  marker="$GR_LASTRUN_DIR/$name"
  if [ -f "$marker" ]; then
    last="$(cat "$marker" 2>/dev/null || echo 0)"
    case "$last" in ''|*[!0-9]*) last=0 ;; esac
    now="$(date +%s)"
    if [ "$last" -gt 0 ]; then
      elapsed=$(( (now - last) / 3600 ))
      if [ "$elapsed" -ge "$expected" ]; then
        "$logfn" "catch-up: 距上次启动 ${elapsed}h(预期 <=${expected}h),机器可能休眠错过调度,本场视为补跑"
      fi
    fi
  fi
  date +%s >"$marker"
}
