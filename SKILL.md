---
name: skill-lens
description: 盘点已安装的 Skill，从会话记录分析自动触发、手动调用和疑似误触发，保存快照并生成可前后对比的 HTML 报告。
disable-model-invocation: true
argument-hint: "[快照备注，比如 修改前 / 修改后]"
---

# skill-lens

只读取文件，**不修改任何设置或 Skill**。修改由用户自己用 `/skills`（个人和项目 Skill）或 `/plugin`（插件 Skill）完成。

脚本在这个 Skill 目录下的 `scripts/skill_lens.py`，只依赖 Python 3 标准库。下面的 `<skill-dir>` 指加载这个 Skill 时显示的 Base directory。

## 首次使用

在终端运行一次 `bash ~/.agents/skills/skill-lens/scripts/first_run.sh`。它会写入成功标准、创建 `~/.claude/skills/skill-lens` 软链接、把 `cleanupPeriodDays` 调到 90 天（先备份 settings.json），然后拍基线快照。

## 步骤

1. **先确认成功标准。** 看 `~/skill-lens/criteria.json` 是否存在、`confirmed` 是否为 true。
   - 不存在或为 false：把默认标准（脚本第一次运行时会生成）念给用户，请用户在**看到任何数据之前**确认或修改数值，然后把 `confirmed` 改成 true。用户不想定也可以跳过，但要告诉他：之后的“达成 / 未达成”只作参考。
2. **拍快照。** 备注用用户给的参数；没给的话问一句，比如“修改前”。当前目录是项目的话，加上 `--project "$PWD"`。
   ```bash
   python3 <skill-dir>/scripts/skill_lens.py snapshot --note "<备注>" --project "$PWD"
   ```
   常用选项：`--days 30`（分析最近多少天，0 = 全部）、`--out ~/skill-lens`。
3. **打开报告。** macOS 用 `open ~/skill-lens/report.html`。
4. **用中文简要汇报**，不要复述整个报告：
   - 模型可见的 Skill 数、常驻 description 的估算字数
   - 疑似误触发的次数，以及具体是哪几组（X → Y）
   - 模型可见但从未被调用的 Skill 数
   - 如果有两个以上快照：对比页签里成功标准的达成情况，以及两次之间环境有没有变化（版本、模型、插件）
5. **不要替用户改设置。** 只提出建议，具体修改让用户自己用 `/skills` 或 `/plugin` 去做。改完后再运行一次第 2 步（备注写“修改后”）来对比。

## 需要知道的限制

- **疑似误触发的判定规则**写在脚本的 `RULE_TEXT` 里。规则改了要把 `RULE_VERSION` 加 1，规则版本不同的快照，误触发相关指标不能直接比较。
- **常驻 description 有两个数。** “实际”来自会话记录里最近一次 `skill_listing`（模型真正看到的清单，只对那个会话的目录成立）；“估算”是扫描文件夹算的，合并了所有项目的项目 Skill。**改完设置后，先新开一个会话，再拍快照**，否则“实际”还是改之前的清单。
- **“连带调用”不算自动触发。** Skill 加载后、用户发新消息前模型又调用的 Skill（比如 /retro 要求调用 writing-for-agents）单独计数，不参与误触发判定。
- 自测：`python3 <skill-dir>/scripts/test_skill_lens.py`（没有输出 = 通过）。
- **会话记录默认只保留约 30 天**（`cleanupPeriodDays`）。要做长期对比，需要在 `~/.claude/settings.json` 里调大这个值。
- **通过 hook 生效的 Skill（比如 ponytail）不经过 Skill 工具调用**，会显示为“未被调用”。
- 会话记录的格式不是公开约定。Claude Code 升级后如果统计结果明显异常，要先检查 `parse_session` 的解析逻辑。
