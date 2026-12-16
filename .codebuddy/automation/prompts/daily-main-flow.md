# CodeBuddy 自动化提示词：每日主流程测试（仅备用）

Kiro 的 `scripts/cron/daily-main-flow.sh` 已在每天 18:00 运行；默认不要在 CodeBuddy 再排一份。只有 Kiro cron 长期不可用、且用户明确要求顶班时使用本模板。

```text
运行 /home/whole/data/src/open-company/scripts/cron/daily-main-flow.sh --force weband。
脚本是既有事实来源，不修改它；结果按脚本约定写入产品 evidence/digest.md，失败写 ~/.local/state/open-company/needs-owner.log。
如果脚本因环境缺少依赖失败，在对话和报告中记 blocked，不自行改写脚本或伪造测试结果。
用 log_activity.py --source codebuddy --role 固件研发与实测 记 done/blocked 一句话。
```

CodeBuddy 自动化需要工作台窗口保持打开；Remote-SSH 还要已有就绪窗口。Kiro cron 没有这个限制，因此优先保留 Kiro 排班。
