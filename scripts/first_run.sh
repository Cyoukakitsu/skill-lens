#!/bin/bash
# skill-lens 首次运行：确认成功标准 → 建软链接 → 调大会话记录保留天数 → 拍基线快照 → 打开报告
# 只改两处：~/.claude/skills/skill-lens（新增软链接）和 ~/.claude/settings.json 的 cleanupPeriodDays（改之前先备份）
set -euo pipefail

SKILL_DIR="$(cd "$(dirname "$0")/.." && pwd)"
CLAUDE_DIR="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
OUT="$HOME/skill-lens"
mkdir -p "$OUT"

echo "1/4 成功标准（在看数据之前确认，相对基线快照）"
if [ ! -f "$OUT/criteria.json" ]; then
  cat > "$OUT/criteria.json" <<'JSON'
{
  "confirmed": true,
  "confirmed_at": "2026-12-07",
  "note": "在看基线数据之前确认的默认标准。ratio 是相对基线快照的比例。",
  "items": [
    {"metric": "listing_chars_est", "label": "常驻 description 总字数", "op": "<=", "ratio": 0.7},
    {"metric": "misfire_rate", "label": "疑似误触发率", "op": "<=", "ratio": 0.5},
    {"metric": "unused_visible", "label": "模型可见但从未被调用的 Skill 数", "op": "<=", "ratio": 0.5}
  ]
}
JSON
  echo "    已写入 $OUT/criteria.json"
else
  echo "    已存在，不覆盖：$OUT/criteria.json"
fi

echo "2/4 让 Claude Code 能用 /skill-lens"
if [ -e "$CLAUDE_DIR/skills/skill-lens" ] || [ -L "$CLAUDE_DIR/skills/skill-lens" ]; then
  echo "    已存在，跳过"
else
  mkdir -p "$CLAUDE_DIR/skills"
  ln -s ../../.agents/skills/skill-lens "$CLAUDE_DIR/skills/skill-lens"
  echo "    已创建软链接 $CLAUDE_DIR/skills/skill-lens"
fi

echo "3/4 会话记录保留天数（cleanupPeriodDays）"
python3 - "$CLAUDE_DIR/settings.json" <<'PY'
import json, shutil, sys, datetime, os
p = sys.argv[1]
target = 90
if not os.path.exists(p):
    json.dump({"cleanupPeriodDays": target}, open(p, "w"), indent=2)
    print(f"    新建 settings.json，cleanupPeriodDays = {target}")
    sys.exit()
try:
    d = json.load(open(p, encoding="utf-8"))
except ValueError as e:
    print(f"    settings.json 解析失败，没有修改：{e}")
    sys.exit()
cur = d.get("cleanupPeriodDays")
if isinstance(cur, int) and cur >= target:
    print(f"    已经是 {cur} 天，不修改")
    sys.exit()
bak = p + ".bak-skill-lens-" + datetime.datetime.now().strftime("%Y%m%d%H%M%S")
shutil.copy2(p, bak)
d["cleanupPeriodDays"] = target
with open(p, "w", encoding="utf-8") as f:
    json.dump(d, f, ensure_ascii=False, indent=2)
    f.write("\n")
print(f"    {cur if cur is not None else '未设置（默认约 30）'} → {target} 天。备份：{bak}")
PY

echo "4/4 拍基线快照"
python3 "$SKILL_DIR/scripts/skill_lens.py" snapshot --days 0 --note "基线（修改前）" --out "$OUT"

if command -v open >/dev/null 2>&1; then
  open "$OUT/report.html" || true
fi
echo
echo "完成。回到 Claude 的对话里说一声“跑完了”。"
