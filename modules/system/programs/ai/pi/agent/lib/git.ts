// Source: github.com/Mic92/dotfiles/blob/main/home/.pi/agent/extensions/_git.ts
import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";

export type Exec = ExtensionAPI["exec"];

export async function git(
  exec: Exec,
  args: string[],
  timeout = 5000,
): Promise<string> {
  const r = await exec("git", args, { timeout });
  return r.code === 0 ? r.stdout.trim() : "";
}

export async function localBase(exec: Exec): Promise<string> {
  const branch = await git(exec, ["branch", "--show-current"]);
  if (branch) {
    const base = await git(exec, [
      "config",
      "--local",
      "--get",
      `branch.${branch}.workmux-base`,
    ]);
    if (base) return base;
  }
  const hasMain = await git(exec, ["rev-parse", "--verify", "-q", "main"]);
  return hasMain ? "main" : "master";
}
