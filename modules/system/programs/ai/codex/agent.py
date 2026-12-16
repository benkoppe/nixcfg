import sys
from pathlib import Path

import tomli_w
import yaml

src, dst = sys.argv[1:]
head, front, body = Path(src).read_text().split("---\n", 2)
if head:
    sys.exit(f"{src}: expected YAML frontmatter")
meta = yaml.safe_load(front)
agent = {
    "name": meta["name"],
    "description": meta["description"],
    "developer_instructions": body.strip() + "\n",
}
with open(dst, "wb") as out:
    tomli_w.dump(agent, out, multiline_strings=True)
