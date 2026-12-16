// Source: https://github.com/dmmulroy/.dotfiles/blob/main/home/.pi/agent/extensions/answer.ts
import { complete, type UserMessage } from "@earendil-works/pi-ai";
import {
  BorderedLoader,
  type ExtensionAPI,
  type ExtensionContext,
} from "@earendil-works/pi-coding-agent";
import {
  AnswerComponent,
  type ExtractedQuestion,
} from "../lib/answer-editor.ts";

interface ExtractionResult {
  questions: ExtractedQuestion[];
}

type ExtractionOutcome =
  | { type: "success"; result: ExtractionResult }
  | { type: "cancelled" }
  | { type: "error"; message: string };

const SYSTEM_PROMPT = `You extract questions from assistant text that still need answers from the user.

Return exactly one JSON object with this shape:
{
  "questions": [
    {
      "question": "Question text",
      "context": "Optional short context"
    }
  ]
}

Rules:
- Extract only questions that require user input.
- Keep questions in the original order.
- Each extracted question must be understandable on its own without requiring the user to reread earlier messages.
- Concisely preserve any context that the user may need to answer the question without needing to reread earlier messages.
- Prefer preserving the original wording with light cleanup over aggressive paraphrasing.
- Preserve all details that could affect the answer, including the subject, options, constraints, file/component names, and requested output format.
- Resolve ambiguous references like "it", "that", "this", or "the above" when nearby text makes the referent clear.
- Keep the question concise only if conciseness does not remove answer-relevant context.
- Do not shorten a question if the shortened version would force the user to scroll up to understand what is being asked.
- If important setup would make the question clearer, include a short context field.
- When unsure, favor completeness and clarity over brevity.
- Do not add commentary outside the JSON object.
- If there are no user-answerable questions, return {"questions": []}.`;

interface ExtractionModelPreference {
  provider: string;
  modelId: string;
}

const EXTRACTION_MODEL_PREFERENCES: readonly ExtractionModelPreference[] = [
  { provider: "openai-codex", modelId: "gpt-5.5" },
  { provider: "anthropic", modelId: "claude-haiku-4-5" },
];

function formatExtractionModelPreferences(
  preferences: readonly ExtractionModelPreference[],
): string {
  return preferences
    .map((candidate) => `${candidate.provider}/${candidate.modelId}`)
    .join(", ");
}

function getTextParts(
  content: Array<{ type: string; text?: string }>,
): string[] {
  return content
    .filter(
      (part): part is { type: "text"; text: string } =>
        part.type === "text" && typeof part.text === "string",
    )
    .map((part) => part.text);
}

function getJsonCandidates(text: string): string[] {
  const candidates = new Set<string>();
  const trimmed = text.trim();

  if (trimmed) {
    candidates.add(trimmed);
  }

  for (const match of text.matchAll(/```(?:json)?\s*([\s\S]*?)```/gi)) {
    const candidate = match[1]?.trim();
    if (candidate) {
      candidates.add(candidate);
    }
  }

  const firstBrace = text.indexOf("{");
  const lastBrace = text.lastIndexOf("}");
  if (firstBrace !== -1 && lastBrace > firstBrace) {
    const candidate = text.slice(firstBrace, lastBrace + 1).trim();
    if (candidate) {
      candidates.add(candidate);
    }
  }

  return [...candidates];
}

function normalizeExtractedQuestions(
  result: ExtractionResult,
): ExtractionResult {
  const seen = new Set<string>();
  const questions: ExtractedQuestion[] = [];

  for (const item of result.questions) {
    const question = item.question.trim();
    const context = item.context?.trim() || undefined;
    if (!question) continue;

    const key = question.toLowerCase();
    if (seen.has(key)) continue;
    seen.add(key);

    questions.push({ question, context });
  }

  return { questions };
}

function parseExtractionResult(text: string): ExtractionOutcome {
  for (const candidate of getJsonCandidates(text)) {
    try {
      const parsed = JSON.parse(candidate) as ExtractionResult;
      if (parsed && Array.isArray(parsed.questions)) {
        return {
          type: "success",
          result: normalizeExtractedQuestions(parsed),
        };
      }
    } catch {
      // Try the next candidate.
    }
  }

  return {
    type: "error",
    message: "Question extraction returned invalid JSON.",
  };
}

function fallbackExtractQuestions(text: string): ExtractionResult {
  const normalized = text.replace(/\r\n?/g, "\n").trim();
  const questionMatches = normalized.match(/[^\n.!?]*\?+(?:["')\]]+)?/g) ?? [];
  const questions = questionMatches
    .map((question) => question.replace(/^[\s>*-]+/, "").trim())
    .filter((question) => question.length > 0)
    .map((question) => ({ question }));

  return normalizeExtractedQuestions({ questions });
}

function findLastCompletedAssistantMessage(ctx: ExtensionContext): {
  text?: string;
  skippedIncomplete: boolean;
} {
  const branch = ctx.sessionManager.getBranch();
  let skippedIncomplete = false;

  for (let i = branch.length - 1; i >= 0; i--) {
    const entry = branch[i]!;
    if (entry.type !== "message") continue;

    const message = entry.message;
    if (message.role !== "assistant") continue;

    const text = getTextParts(message.content).join("\n").trim();
    if (message.stopReason !== "stop") {
      skippedIncomplete = true;
      continue;
    }

    if (!text) continue;
    return { text, skippedIncomplete };
  }

  return { skippedIncomplete };
}

async function extractQuestions(
  ctx: ExtensionContext,
  text: string,
): Promise<ExtractionOutcome> {
  for (const { provider, modelId } of EXTRACTION_MODEL_PREFERENCES) {
    const model = ctx.modelRegistry.find(provider, modelId);
    if (!model) continue;

    const auth = await ctx.modelRegistry.getApiKeyAndHeaders(model);
    if (!auth.ok) continue;

    const message: UserMessage = {
      role: "user",
      content: [{ type: "text", text }],
      timestamp: Date.now(),
    };
    return ctx.ui.custom<ExtractionOutcome>((tui, theme, _kb, done) => {
      const loader = new BorderedLoader(
        tui,
        theme,
        `Extracting questions using ${model.provider}/${model.id}...`,
      );
      loader.onAbort = () => done({ type: "cancelled" });
      complete(
        model,
        { systemPrompt: SYSTEM_PROMPT, messages: [message] },
        {
          apiKey: auth.apiKey,
          headers: auth.headers,
          signal: loader.signal,
          ...(model.provider === "openai-codex"
            ? { reasoningEffort: "none" }
            : {}),
        },
      )
        .then((response) => {
          if (response.stopReason === "aborted")
            return done({ type: "cancelled" });
          const output = getTextParts(response.content).join("\n").trim();
          const parsed = parseExtractionResult(output);
          if (parsed.type === "success") return done(parsed);

          const result = fallbackExtractQuestions(text);
          done(
            !output || result.questions.length
              ? { type: "success", result }
              : parsed,
          );
        })
        .catch((error) =>
          done({
            type: "error",
            message: error instanceof Error ? error.message : String(error),
          }),
        );
      return loader;
    });
  }

  return {
    type: "error",
    message: `No extraction model available. Checked: ${formatExtractionModelPreferences(EXTRACTION_MODEL_PREFERENCES)}`,
  };
}

export default function (pi: ExtensionAPI) {
  const answerHandler = async (ctx: ExtensionContext) => {
    if (!ctx.hasUI) {
      ctx.ui.notify("answer requires interactive mode", "error");
      return;
    }

    if (!ctx.model) {
      ctx.ui.notify("No model selected", "error");
      return;
    }

    const { text: lastAssistantText, skippedIncomplete } =
      findLastCompletedAssistantMessage(ctx);
    if (!lastAssistantText) {
      ctx.ui.notify(
        skippedIncomplete
          ? "No completed assistant message found yet"
          : "No assistant messages found",
        "error",
      );
      return;
    }

    if (skippedIncomplete) {
      ctx.ui.notify("Using the last completed assistant message", "warning");
    }

    const extractionOutcome = await extractQuestions(ctx, lastAssistantText);

    if (extractionOutcome.type === "cancelled") {
      ctx.ui.notify("Cancelled", "info");
      return;
    }

    if (extractionOutcome.type === "error") {
      ctx.ui.notify(extractionOutcome.message, "error");
      return;
    }

    if (extractionOutcome.result.questions.length === 0) {
      ctx.ui.notify(
        "No questions found in the selected assistant message",
        "info",
      );
      return;
    }

    const answersResult = await ctx.ui.custom<string | null>(
      (tui, theme, _kb, done) => {
        return new AnswerComponent(
          extractionOutcome.result.questions,
          tui,
          theme,
          done,
        );
      },
    );

    if (answersResult === null) {
      ctx.ui.notify("Cancelled", "info");
      return;
    }

    if (ctx.isIdle()) {
      pi.sendUserMessage(answersResult);
    } else {
      pi.sendUserMessage(answersResult, { deliverAs: "followUp" });
      ctx.ui.notify("Answers queued as a follow-up message", "info");
    }
  };

  pi.registerCommand("answer", {
    description:
      "Extract questions from the last completed assistant message into an interactive Q&A",
    handler: async (_args, ctx) => answerHandler(ctx),
  });

  pi.registerShortcut("ctrl+.", {
    description: "Extract and answer questions",
    handler: answerHandler,
  });
}
