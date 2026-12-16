// Ported from aldoborrero/agent-kit.
// Source: github.com/Mic92/dotfiles/blob/main/home/.pi/agent/extensions/btw.ts
import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";

export default function (pi: ExtensionAPI) {
  pi.registerCommand("btw", {
    description:
      "Ask a quick side question (ephemeral, no tools, doesn't pollute context)",
    handler: async (args, ctx) => {
      const question = args.trim();
      if (!question) {
        ctx.ui.notify("Usage: /btw <question>", "error");
        return;
      }

      pi.sendMessage(
        {
          customType: "btw",
          content: `[BTW — side question, answer briefly without using any tools]\n\n${question}`,
          display: true,
        },
        { triggerTurn: true },
      );
    },
  });

  pi.on("context", async ({ messages }) => {
    // Keep the pending question, but remove previous questions and their replies.
    const isQuestion = (i: number) => {
      const message = messages[i];
      return message?.role === "custom" && message.customType === "btw";
    };
    return {
      messages: messages.filter((message, i) => {
        if (isQuestion(i)) return i === messages.length - 1;
        return message.role !== "assistant" || !isQuestion(i - 1);
      }),
    };
  });
}
