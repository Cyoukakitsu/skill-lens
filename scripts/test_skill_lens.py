#!/usr/bin/env python3
"""skill_lens 的自测：python3 test_skill_lens.py（没有输出 = 全部通过）"""
import datetime as dt
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import skill_lens as sl

T0 = dt.datetime(2026, 1, 1, tzinfo=dt.timezone.utc)


def ev(sec, kind, **kw):
    return {"ts": T0 + dt.timedelta(seconds=sec), "kind": kind, **kw}


def kinds(events):
    return [e["kind"] for e in events if e["kind"] not in ("prose", "manual", "builtin_cmd", "interrupt")]


# 斜杠命令 → 同名回显；之后模型又调的 Skill → 连带
e = [ev(0, "manual", skill="retro"), ev(1, "skill_call", skill="retro"),
     ev(2, "skill_call", skill="writing-for-agents"), ev(100, "manual", skill="ask-matt")]
assert sl.classify_and_flag(e) == [] and kinds(e) == ["slash_echo", "chained"], kinds(e)

# 用户消息 → 自动；同一轮里接着调的 → 连带；4 分钟后中断 → 超出 R2 时间窗，不算
e = [ev(0, "prose", text="执行吧"), ev(1, "skill_call", skill="plans"),
     ev(2, "skill_call", skill="tdd"), ev(240, "interrupt")]
assert sl.classify_and_flag(e) == [] and kinds(e) == ["auto", "chained"], kinds(e)

# 自动触发后 30 秒中断 → R2
e = [ev(0, "prose", text="帮我看看"), ev(1, "skill_call", skill="x"), ev(30, "interrupt")]
f = sl.classify_and_flag(e)
assert [x["rule"] for x in f] == ["R2"], f

# 自动触发 X，下一条就手动调了 Y → R1
e = [ev(0, "prose", text="review 一下"), ev(1, "skill_call", skill="x"), ev(60, "manual", skill="y")]
f = sl.classify_and_flag(e)
assert [(x["rule"], x["then"]) for x in f] == [("R1", "y")], f

# 消息里点名 /x → named，即使前面已经加载过别的 Skill
e = [ev(0, "prose", text="先 /a 再 /b"), ev(1, "skill_call", skill="a"), ev(2, "skill_call", skill="b")]
sl.classify_and_flag(e)
assert kinds(e) == ["named", "named"], kinds(e)

# skill_listing 解析：description 可以跨行，name-only 的条目没有冒号
content = "- code-review: Review changes.\n  second line\n- ponytail:ponytail: Lazy mode.\n- bare"
d = sl.parse_listing(content, ["code-review", "ponytail:ponytail", "bare"])
assert d == {"code-review": "Review changes.\n  second line", "ponytail:ponytail": "Lazy mode.", "bare": ""}, d

# 短名字不能抢走 "x:y" 那一行
d = sl.parse_listing("- ponytail:ponytail: A.\n- ponytail: B.", ["ponytail", "ponytail:ponytail"])
assert d == {"ponytail:ponytail": "A.", "ponytail": "B."}, d
