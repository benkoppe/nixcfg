// Source: https://github.com/dmmulroy/.dotfiles/blob/main/home/.pi/agent/extensions/answer.ts
import type { Theme } from "@earendil-works/pi-coding-agent";
import {
  type Component,
  type Focusable,
  Editor,
  type EditorTheme,
  Key,
  matchesKey,
  type TUI,
  truncateToWidth,
  visibleWidth,
  wrapTextWithAnsi,
} from "@earendil-works/pi-tui";

export interface ExtractedQuestion {
  question: string;
  context?: string;
}

function buildAnswerMessage(
  questions: ExtractedQuestion[],
  answers: string[],
): string {
  const lines = ["Here are my answers to your questions:", ""];

  for (let i = 0; i < questions.length; i++) {
    const question = questions[i]!;
    const answer = answers[i]?.trim() || "(no answer)";

    lines.push(`Q: ${question.question}`);
    if (question.context) {
      lines.push(`Context: ${question.context}`);
    }
    lines.push(`A: ${answer}`);

    if (i < questions.length - 1) {
      lines.push("");
    }
  }

  return lines.join("\n");
}

export class AnswerComponent implements Component, Focusable {
  private _focused = false;

  get focused(): boolean {
    return this._focused;
  }

  set focused(value: boolean) {
    this._focused = value;
    this.editor.focused = value;
  }

  private readonly answers: string[];
  private readonly editor: Editor;
  private currentIndex = 0;
  private showingConfirmation = false;
  private cachedWidth?: number;
  private cachedLines?: string[];

  constructor(
    private readonly questions: ExtractedQuestion[],
    private readonly tui: TUI,
    private readonly theme: Theme,
    private readonly done: (result: string | null) => void,
  ) {
    this.answers = questions.map(() => "");

    const editorTheme: EditorTheme = {
      borderColor: (text: string) => this.theme.fg("borderAccent", text),
      selectList: {
        selectedPrefix: (text: string) => this.theme.fg("accent", text),
        selectedText: (text: string) => this.theme.fg("accent", text),
        description: (text: string) => this.theme.fg("muted", text),
        scrollInfo: (text: string) => this.theme.fg("dim", text),
        noMatch: (text: string) => this.theme.fg("warning", text),
      },
    };

    this.editor = new Editor(this.tui, editorTheme);
    this.editor.disableSubmit = true;
    this.editor.onChange = () => {
      this.invalidate();
      this.tui.requestRender();
    };
  }

  private border(text: string): string {
    return this.theme.fg("border", text);
  }

  private saveCurrentAnswer(): void {
    this.answers[this.currentIndex] = this.editor.getText();
  }

  private answeredCount(): number {
    this.saveCurrentAnswer();
    return this.answers.filter((answer) => answer.trim().length > 0).length;
  }

  private navigateTo(index: number): void {
    if (index < 0 || index >= this.questions.length) return;
    this.saveCurrentAnswer();
    this.currentIndex = index;
    this.editor.setText(this.answers[index] || "");
    this.showingConfirmation = false;
    this.invalidate();
  }

  private submit(): void {
    this.saveCurrentAnswer();
    this.done(buildAnswerMessage(this.questions, this.answers));
  }

  handleInput(data: string): void {
    if (this.showingConfirmation) {
      if (matchesKey(data, Key.enter) || data.toLowerCase() === "y") {
        this.submit();
        return;
      }
      if (
        matchesKey(data, Key.escape) ||
        matchesKey(data, Key.ctrl("c")) ||
        data.toLowerCase() === "n"
      ) {
        this.showingConfirmation = false;
        this.invalidate();
        this.tui.requestRender();
        return;
      }
      return;
    }

    if (matchesKey(data, Key.escape) || matchesKey(data, Key.ctrl("c"))) {
      this.done(null);
      return;
    }

    const last = this.currentIndex === this.questions.length - 1;
    const empty = this.editor.getText() === "";
    const enter =
      matchesKey(data, Key.enter) && !matchesKey(data, Key.shift("enter"));
    if (matchesKey(data, Key.tab) || enter) {
      if (last) {
        this.saveCurrentAnswer();
        this.showingConfirmation = true;
        this.invalidate();
      } else {
        this.navigateTo(this.currentIndex + 1);
      }
    } else if (
      matchesKey(data, Key.shift("tab")) ||
      (empty && this.currentIndex > 0 && matchesKey(data, Key.up))
    ) {
      this.navigateTo(this.currentIndex - 1);
    } else if (empty && !last && matchesKey(data, Key.down)) {
      this.navigateTo(this.currentIndex + 1);
    } else {
      this.editor.handleInput(data);
      this.invalidate();
    }
    this.tui.requestRender();
  }

  render(width: number): string[] {
    if (this.cachedLines && this.cachedWidth === width) {
      return this.cachedLines;
    }

    const lines: string[] = [];
    const boxWidth = Math.min(Math.max(width, 1), 120);
    const innerWidth = Math.max(1, boxWidth - 2);
    const contentWidth = Math.max(1, innerWidth - 2);
    const question = this.questions[this.currentIndex]!;
    const answered = this.answeredCount();
    const unanswered = this.questions.length - answered;

    const pushBoxLine = (content = "") => {
      const line = truncateToWidth(content, innerWidth, "…");
      const padding = Math.max(0, innerWidth - visibleWidth(line));
      lines.push(
        this.border("│") + line + " ".repeat(padding) + this.border("│"),
      );
    };

    lines.push(this.border(`╭${"─".repeat(innerWidth)}╮`));
    pushBoxLine(
      ` ${this.theme.fg("accent", this.theme.bold("Questions"))}${this.theme.fg("dim", ` (${this.currentIndex + 1}/${this.questions.length})`)}`,
    );
    pushBoxLine(
      ` ${this.theme.fg("muted", `Answered ${answered}/${this.questions.length}`)}`,
    );
    pushBoxLine(
      ` ${this.questions
        .map((_, index) => {
          const label = String(index + 1);
          if (index === this.currentIndex) {
            return this.theme.bg(
              "selectedBg",
              this.theme.fg("text", ` ${label} `),
            );
          }
          if (this.answers[index]?.trim()) {
            return this.theme.fg("success", label);
          }
          return this.theme.fg("dim", label);
        })
        .join(" ")}`,
    );
    lines.push(this.border(`├${"─".repeat(innerWidth)}┤`));

    for (const line of wrapTextWithAnsi(
      `${this.theme.bold("Q: ")}${question.question}`,
      contentWidth,
    )) {
      pushBoxLine(` ${line}`);
    }

    if (question.context) {
      pushBoxLine();
      for (const line of wrapTextWithAnsi(
        this.theme.fg("muted", `Context: ${question.context}`),
        contentWidth,
      )) {
        pushBoxLine(` ${line}`);
      }
    }

    pushBoxLine();

    const answerPrefix = this.theme.bold("A: ");
    const answerPrefixWidth = visibleWidth(answerPrefix);
    const editorWidth = Math.max(1, contentWidth - answerPrefixWidth);
    const editorLines = this.editor.render(editorWidth);
    for (let i = 1; i < editorLines.length - 1; i++) {
      const prefix = i === 1 ? answerPrefix : " ".repeat(answerPrefixWidth);
      pushBoxLine(` ${prefix}${editorLines[i]}`);
    }

    pushBoxLine();
    lines.push(this.border(`├${"─".repeat(innerWidth)}┤`));

    if (this.showingConfirmation) {
      const message =
        unanswered > 0
          ? ` Submit answers? ${unanswered} unanswered ${unanswered === 1 ? "item" : "items"} will be sent as '(no answer)'. Enter/y confirm • Esc/n back`
          : " Submit answers? Enter/y confirm • Esc/n back";
      pushBoxLine(
        this.theme.fg("warning", truncateToWidth(message, innerWidth - 1, "…")),
      );
    } else {
      const controls =
        " Tab/Enter next • Shift+Tab previous • Shift+Enter newline • Esc cancel";
      pushBoxLine(
        this.theme.fg("dim", truncateToWidth(controls, innerWidth - 1, "…")),
      );
    }

    lines.push(this.border(`╰${"─".repeat(innerWidth)}╯`));

    this.cachedWidth = width;
    this.cachedLines = lines;
    return lines;
  }

  invalidate(): void {
    this.cachedWidth = undefined;
    this.cachedLines = undefined;
  }
}
