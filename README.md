**中文** | [日本語](README.ja.md)

# skill-lens

给 Claude Code 的 Skill 做体检：从你自己的会话记录里统计每个 Skill 实际被怎么调用、有没有被误触发、常驻上下文占了多少，保存成快照，生成可以前后对比的 HTML 报告。

Skill 装多了以后，常见的担心是“描述相近的 Skill 会不会撞车”“装了一堆却用不上，白占上下文”。这些问题光看 description 只能猜，skill-lens 用真实的使用记录来回答。

- **只读取文件**，不修改任何设置或 Skill
- 只依赖 **Python 3 标准库**
- 报告是一个独立的 HTML 文件，用浏览器直接打开，不需要服务器

## 它会告诉你什么

| 类别 | 内容 |
|---|---|
| 盘点 | 每个 Skill 的来源（个人 / 项目 / 插件 / claude.ai 同步 / 内置）、模型能否看到、description 长度、是否超过 1,536 字被截断 |
| 常驻成本 | 模型实际看到的 Skill 清单和 description 总字数（取自会话记录），以及按文件扫描的估算值 |
| 使用记录 | 每个 Skill 的调用次数，分成四类：**自动触发**（模型自己决定）、**点名触发**（你在消息里写了 `/名字`）、**手动调用**（斜杠命令）、**连带调用**（某个 Skill 的流程里又调用了别的 Skill） |
| 疑似误触发 | 按事先定好的规则标出可疑记录，方便你回到原始对话核实 |
| 前后对比 | 选两张快照，逐项对比指标，并对照你事先定好的成功标准判断是否达成 |

## 安装

```bash
git clone https://github.com/Cyoukakitsu/skill-lens.git ~/.agents/skills/skill-lens
bash ~/.agents/skills/skill-lens/scripts/first_run.sh
```

`first_run.sh` 会依次：

1. 写入成功标准 `~/skill-lens/criteria.json`（已存在则不覆盖）
2. 创建软链接 `~/.claude/skills/skill-lens`，让 Claude Code 里可以用 `/skill-lens`
3. 把 `~/.claude/settings.json` 的 `cleanupPeriodDays` 调到 90 天（会话记录默认只保留约 30 天；修改前先备份）
4. 拍第一张快照（基线），打开报告

> **成功标准请在看数据之前定好。** `first_run.sh` 写入的是作者使用的默认值（常驻字数降到 70%、误触发率减半、未使用 Skill 数减半）。想用自己的标准，先创建 `~/skill-lens/criteria.json` 再运行。

## 使用

在 Claude Code 里：

```
/skill-lens 修改前
```

或者直接在终端运行：

```bash
python3 ~/.agents/skills/skill-lens/scripts/skill_lens.py snapshot --days 0 --note "修改前"
open ~/skill-lens/report.html
```

| 选项 | 说明 |
|---|---|
| `--note` | 快照备注，比如“修改前”“修改后” |
| `--days` | 分析最近多少天的会话记录，`0` = 全部（默认 30） |
| `--project` | 额外扫描的项目目录，可以指定多次 |
| `--out` | 输出目录（默认 `~/skill-lens`） |

`render` 子命令只用已有快照重新生成 HTML。

### 推荐流程

1. 定好成功标准 → 拍基线快照
2. 看报告，到原始对话里核实疑似误触发
3. 一次性做完所有修改（`skillOverrides`、`/plugin` 等），记下改了什么
4. **新开一个 Claude Code 会话**，再拍“修改后”快照（实际清单取自最近一次会话开始时的记录）
5. 使用记录类指标要积累一段时间（比如两周）再对比

## 疑似误触发的判定规则（v2）

先分类：某个 Skill 加载之后、你发出下一条消息之前，模型又调用的 Skill 算 **连带调用**，不参与判定。对模型 **自动触发** 的 Skill X：

- **R1**：接下来 2 条用户消息之内，你手动调用了另一个 Skill Y
- **R2**：X 触发后 120 秒之内、你发出下一条消息之前，你中断了执行

满足任意一条即记为疑似误触发。只统计主会话，不统计 subagent。规则写在 `skill_lens.py` 的 `RULE_TEXT` 里；改规则时要把 `RULE_VERSION` 加 1，规则版本不同的快照，误触发相关指标不能直接比较。

规则标出的只是“疑似”，结论要回到原始对话里看。

## 限制

- 会话记录（`~/.claude/projects/*.jsonl`）的格式不是公开约定。Claude Code 升级后如果数字明显异常，先检查 `parse_session` 的解析逻辑。
- 只统计 Claude Code 的会话。claude.ai 网页版和 Cowork 里的使用情况不在本地记录里，所以那边常用的 Skill 在这里也可能显示为“未被调用”。
- 通过 hook 生效的 Skill（比如常驻的模式类插件）不经过 Skill 工具调用，会显示为“未被调用”。
- 插件里的 Skill 不受 `skillOverrides` 控制，要用 `/plugin` 管理。
- “实际清单”只对拍摄它的那个会话的工作目录成立；项目 Skill 因目录而异。

## 文件结构

```
SKILL.md                  Claude Code 加载的 Skill 说明（/skill-lens）
scripts/skill_lens.py     收集、快照、生成报告
scripts/first_run.sh      首次运行
scripts/test_skill_lens.py  自测：python3 scripts/test_skill_lens.py（没有输出 = 通过）
assets/report.html        报告模板
```
