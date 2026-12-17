#!/usr/bin/env node
// 校验 companies/**/tasks/*.md 的 frontmatter,并可选校验它与 Kiro steering 的配对。
// 用法: node scripts/validate-tasks.mjs [--check-steering]
//   --check-steering  额外要求每个 task <id>.md 都有 .kiro/steering/task-<id>.md
//   --strict          等价于 --check-steering,并作为 CI 的严格模式入口
// 退出码: 0 全部通过 / 1 有错误。零依赖,Node 18+。
// 这是任务定义的单一校验入口:CI、cron meta 自检、IDE 收尾都调它,保证"配置即代码、改完走 review"。

import { existsSync, readdirSync, readFileSync, statSync } from "node:fs";
import { basename, dirname, join, relative, resolve } from "node:path";
import { fileURLToPath } from "node:url";

const __dirname = dirname(fileURLToPath(import.meta.url));
const repoRoot = resolve(__dirname, "..");
const companiesRoot = join(repoRoot, "companies");
const steeringDir = join(repoRoot, ".kiro", "steering");

const ALLOWED_PERIODS = new Set(["day", "week", "month"]);
// 受控写:缺省(不写 writes)= 只读;下面是可以显式声明的写入作用域。
const ALLOWED_WRITES = new Set(["repo", "release", "external", "docs", "evidence"]);
const args = new Set(process.argv.slice(2));
const checkSteering = args.has("--check-steering") || args.has("--strict");

const errors = [];
function fail(file, msg) {
  errors.push(`${relative(repoRoot, file)}: ${msg}`);
}
function unquote(s) {
  return s.replace(/^['"]|['"]$/g, "");
}

function walk(dir, out = []) {
  if (!existsSync(dir)) return out;
  for (const name of readdirSync(dir).sort()) {
    const p = join(dir, name);
    if (statSync(p).isDirectory()) walk(p, out);
    else if (name.endsWith(".md")) out.push(p);
  }
  return out;
}

// 极简 frontmatter 解析:支持 key: value、两空格缩进子键、`- item` 列表、`[]` 空数组。
// 只用于校验字段合法性,不是通用 YAML 实现。
function parseFrontmatter(text) {
  const m = /^---\r?\n([\s\S]*?)\r?\n---/.exec(text);
  if (!m) return null;
  const data = {};
  let pending = null;
  for (const raw of m[1].split(/\r?\n/)) {
    if (!raw.trim() || raw.trim().startsWith("#")) continue;
    const indent = /^(\s*)/.exec(raw)[1].length;
    if (indent === 0) {
      pending = null;
      const kv = /^([A-Za-z0-9_-]+):\s*(.*)$/.exec(raw);
      if (!kv) { data.__bad__ = raw.trim(); continue; }
      const key = kv[1];
      const val = kv[2].trim();
      if (val === "") { pending = key; data[key] = null; }
      else if (val === "[]") data[key] = [];
      else if (val.startsWith("[") && val.endsWith("]")) {
        // 内联数组,如 writes: [repo, evidence];空元素丢弃。
        data[key] = val.slice(1, -1).split(",").map((s) => unquote(s.trim())).filter(Boolean);
      }
      else data[key] = unquote(val);
    } else if (pending && indent >= 2) {
      const item = /^\s*-\s+(.+)$/.exec(raw);
      if (item) {
        if (!Array.isArray(data[pending])) data[pending] = [];
        data[pending].push(unquote(item[1].trim()));
      } else {
        const kv = /^\s*([A-Za-z0-9_-]+):\s*(.*)$/.exec(raw);
        if (kv) {
          if (data[pending] === null || typeof data[pending] !== "object") data[pending] = {};
          data[pending][kv[1]] = unquote(kv[2].trim());
        }
      }
    }
  }
  for (const k of Object.keys(data)) if (data[k] === null) data[k] = {};
  return data;
}

// 5 段 cron:允许 *、*/n、数字、a-b、a,b、a-b/n,并按段约束范围。
function validCron(expr) {
  const parts = String(expr).trim().split(/\s+/);
  if (parts.length !== 5) return false;
  const ranges = [[0, 59], [0, 23], [1, 31], [1, 12], [0, 7]];
  return parts.every((part, i) => {
    const [lo, hi] = ranges[i];
    return part.split(",").every((chunk) => {
      const step = /^(.+)\/(\d+)$/.exec(chunk);
      const body = step ? step[1] : chunk;
      if (step && Number(step[2]) < 1) return false;
      if (body === "*") return true;
      const range = /^(\d+)(?:-(\d+))?$/.exec(body);
      if (!range) return false;
      const a = Number(range[1]);
      const b = range[2] === undefined ? a : Number(range[2]);
      return a >= lo && a <= hi && b >= lo && b <= hi && b >= a;
    });
  });
}

const taskFiles = walk(companiesRoot).filter(
  (p) => /[\\/]tasks[\\/][^\\/]+\.md$/.test(p)
);

for (const file of taskFiles) {
  const text = readFileSync(file, "utf8");
  const fm = parseFrontmatter(text);
  if (!fm) { fail(file, "缺少 YAML frontmatter(以 --- 包裹)"); continue; }
  if (fm.__bad__) fail(file, `frontmatter 行无法解析: ${fm.__bad__}`);

  if (typeof fm.title !== "string" || !fm.title.trim()) fail(file, "title 必填且非空");
  if (fm.period !== undefined && !ALLOWED_PERIODS.has(String(fm.period))) {
    fail(file, `period 非法(允许 ${[...ALLOWED_PERIODS].join("/")}): ${fm.period}`);
  }

  const trigger = fm.trigger && typeof fm.trigger === "object" ? fm.trigger : {};
  if (trigger.schedule !== undefined && !validCron(trigger.schedule)) {
    fail(file, `trigger.schedule 不是合法 5 段 cron: ${trigger.schedule}`);
  }
  if (trigger.guard !== undefined) {
    // guards/ 相对的是 tasks/ 的上一级(project)目录。
    const guardPath = resolve(dirname(file), "..", String(trigger.guard));
    if (!existsSync(guardPath)) fail(file, `trigger.guard 文件不存在: ${trigger.guard}`);
  }

  if (fm.followUp !== undefined) {
    const fu = fm.followUp && typeof fm.followUp === "object" ? fm.followUp : {};
    if (fu.maxPerDay !== undefined && (!/^\d+$/.test(String(fu.maxPerDay)) || Number(fu.maxPerDay) < 1)) {
      fail(file, `followUp.maxPerDay 必须是正整数: ${fu.maxPerDay}`);
    }
  }
  if (fm.computer !== undefined && !["true", "false"].includes(String(fm.computer))) {
    fail(file, `computer 必须是 true/false: ${fm.computer}`);
  }
  // 缺省 writes = 只读,不报错;一旦声明,必须是允许的作用域数组。
  if (fm.writes !== undefined) {
    if (!Array.isArray(fm.writes)) fail(file, "writes 必须是数组(省略表示只读)");
    else for (const w of fm.writes) {
      if (!ALLOWED_WRITES.has(String(w))) {
        fail(file, `writes 含非法值 ${w}(允许 ${[...ALLOWED_WRITES].join("/")})`);
      }
    }
  }

  if (checkSteering) {
    const id = basename(file, ".md");
    const steering = join(steeringDir, `task-${id}.md`);
    if (!existsSync(steering)) {
      fail(file, `缺少 Kiro 配对:.kiro/steering/task-${id}.md`);
    }
  }
}

if (errors.length) {
  console.error(`任务定义校验失败(${errors.length} 处):`);
  for (const e of errors) console.error(`  - ${e}`);
  process.exit(1);
}
const mode = checkSteering ? "(含双工具配对)" : "";
console.log(`✓ ${taskFiles.length} 个任务定义校验通过${mode}${checkSteering ? ";writes 缺省=只读" : ""}`);
