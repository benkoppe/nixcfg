import type {
  ExtensionAPI,
  SessionEntry,
} from "@earendil-works/pi-coding-agent";
import { truncateToWidth, visibleWidth } from "@earendil-works/pi-tui";

function contextTokens(branch: SessionEntry[]): number {
  for (let i = branch.length - 1; i >= 0; i--) {
    const entry = branch[i]!;
    if (entry.type !== "message") continue;
    const message = entry.message;
    if (message.role !== "assistant" || message.stopReason === "aborted")
      continue;
    const { input, output, cacheRead, cacheWrite } = message.usage;
    return input + output + cacheRead + cacheWrite;
  }
  return 0;
}

function formatTokens(n: number): string {
  if (n < 1000) return n.toString();
  if (n < 10000) return `${(n / 1000).toFixed(1)}k`;
  if (n < 1000000) return `${Math.round(n / 1000)}k`;
  return `${(n / 1000000).toFixed(1)}M`;
}

export default function (pi: ExtensionAPI) {
  pi.on("session_start", (_event, ctx) => {
    ctx.ui.setFooter((tui, theme, footerData) => ({
      dispose: footerData.onBranchChange(() => tui.requestRender()),
      invalidate() {},
      render(width) {
        const home = process.env.HOME;
        const cwd =
          home && ctx.cwd.startsWith(home)
            ? "~" + ctx.cwd.slice(home.length)
            : ctx.cwd;
        const branch = footerData.getGitBranch();
        const separator = theme.fg("dim", " │ ");
        const parts = [theme.fg("muted", cwd)];
        if (branch) parts.push(theme.fg("accent", ` ${branch}`));
        parts.push(...footerData.getExtensionStatuses().values());
        const left = parts.join(separator);

        const used = contextTokens(ctx.sessionManager.getBranch());
        const limit = ctx.model?.contextWindow || 0;
        const percent = limit > 0 ? (used / limit) * 100 : 0;
        const color =
          percent > 90 ? "error" : percent > 70 ? "warning" : "success";
        const right =
          theme.fg(color, formatTokens(used)) +
          theme.fg("dim", "/") +
          theme.fg("accent", formatTokens(limit)) +
          separator +
          theme.fg("toolTitle", ctx.model?.id || "no-model");

        const pad = " ".repeat(
          Math.max(1, width - visibleWidth(left) - visibleWidth(right)),
        );
        return [truncateToWidth(left + pad + right, width)];
      },
    }));
  });
}
