import json
import os
from pathlib import Path

instructions = Path(__file__).with_name("AGENTS.md").read_text(encoding="utf-8")
if os.environ.get("HERDR_DESK") == "1":
    skill = Path.home() / ".agents/skills/herdr-desk/SKILL.md"
    instructions += f"\n\nHerdr の desk として `{skill}` を読み、ファイルの手順に従ってください。\n"

print(
    json.dumps(
        {
            "hookSpecificOutput": {
                "hookEventName": "SessionStart",
                "additionalContext": instructions,
            }
        }
    )
)
