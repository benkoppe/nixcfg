// Source: github.com/Mic92/dotfiles/blob/main/home/.pi/agent/extensions/proc-title.ts
import { execFile } from "node:child_process";
import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";

function git(args: string[], cwd: string): Promise<string | null> {
  return new Promise((resolve) => {
    execFile("git", args, { cwd, timeout: 2000 }, (err, stdout) => {
      resolve(err ? null : stdout.trim());
    });
  });
}

export default function procTitle(pi: ExtensionAPI) {
  pi.on("session_start", async (_event, ctx) => {
    const branch = await git(["branch", "--show-current"], ctx.cwd);
    if (branch === null) return; // not a git repo / git missing
    const label =
      branch ||
      (await git(["rev-parse", "--short", "HEAD"], ctx.cwd).then((s) =>
        s ? `@${s}` : null,
      ));
    if (label) process.title = `pi [${label}]`;
  });
}
