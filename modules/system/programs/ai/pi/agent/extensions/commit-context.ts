// Source: github.com/Mic92/dotfiles/blob/main/home/.pi/agent/extensions/commit-context.ts
import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";

import { git } from "../lib/git.ts";

const COMMIT_PROMPT = `
Commit the changes using this style:

- when writing commit messages focus on the WHY rather than the WHAT.
- imperative mood
- concise, no conventional commit prefixes
- optionally use a context prefix when it adds clarity (e.g., "docs:", "cli:")
- paragraphs instead of bullet points

If nothing is staged, stage all changes first (\`git add -A\`).
If there are untracked files relevant to the change, include them.

If the changes cover multiple unrelated concerns, split them into separate
logical commits rather than one large commit.
`.trim();

export default function (pi: ExtensionAPI) {
  pi.registerCommand("commit", {
    description: "Commit staged changes (or all if nothing staged)",
    handler: async () => {
      const [status, log] = await Promise.all([
        git(pi.exec, ["status"]),
        git(pi.exec, ["log", "--oneline", "-5"]),
      ]);

      const gitContext = [
        "## Current git state",
        "",
        "### git status",
        "```",
        status,
        "```",
        "",
        "### git log --oneline -5",
        "```",
        log,
        "```",
      ].join("\n");

      pi.sendUserMessage(`${COMMIT_PROMPT}\n\n${gitContext}`, {
        deliverAs: "followUp",
      });
    },
  });
}
