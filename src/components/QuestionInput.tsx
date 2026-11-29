import type { Question } from "@/content/publicTypes";
import { playClick } from "@/lib/sfx";
import { cn } from "@/lib/utils";
import {
  isMatchingAnswer,
  optionText,
  questionType,
  visibleOptions,
  type AnswerValue,
  type ChoiceKey,
} from "@/lib/quizAnswer";

function SplitBlank({
  sentence,
  answer,
}: {
  sentence: string;
  answer: string;
}) {
  const parts = sentence.split("{{blank}}");
  const before = parts[0] ?? sentence;
  const after = parts.length > 1 ? parts.slice(1).join("{{blank}}") : "";

  return (
    <p className="text-base leading-8 text-slate-800 md:text-lg md:leading-9">
      {before}
      <span
        className={cn(
          "mx-1 inline-block min-w-[7rem] rounded-lg border-b-2 px-2 py-0.5 text-center align-baseline font-bold",
          answer
            ? "border-forest/40 bg-forest/10 text-forest"
            : "border-slate-300 bg-slate-50 text-slate-400",
        )}
      >
        {answer || "__________"}
      </span>
      {after}
    </p>
  );
}

export default function QuestionInput({
  question,
  value,
  onChange,
  disabled = false,
}: {
  question: Question;
  value: AnswerValue | undefined;
  onChange: (value: AnswerValue) => void;
  disabled?: boolean;
}) {
  const type = questionType(question);

  if (type === "MCQ") {
    const selected = typeof value === "string" ? value : "";
    return (
      <div className="mt-5 grid gap-3" role="radiogroup" aria-label="Pilihan jawapan">
        {visibleOptions(question).map((key) => {
          const active = selected === key;
          return (
            <button
              key={key}
              type="button"
              role="radio"
              aria-checked={active}
              disabled={disabled}
              onClick={() => {
                if (disabled) return;
                playClick();
                onChange(key as ChoiceKey);
              }}
              className={cn(
                "transition-soft flex w-full items-start gap-3.5 rounded-2xl border-2 px-4 py-3.5 text-left text-[15px] disabled:cursor-default",
                active
                  ? "border-grape bg-grape-light/60 font-semibold shadow-md shadow-grape/10"
                  : "border-slate-200 bg-white hover:border-grape/40 hover:bg-grape-light/20",
              )}
            >
              <span
                className={cn(
                  "mt-0.5 flex h-7 w-7 shrink-0 items-center justify-center rounded-xl text-xs font-extrabold",
                  active
                    ? "bg-gradient-to-br from-grape to-grape-dark text-white"
                    : "bg-slate-100 text-slate-500",
                )}
              >
                {key}
              </span>
              <span className="text-slate-700">{optionText(question, key)}</span>
            </button>
          );
        })}
      </div>
    );
  }

  if (type === "TRUE_FALSE") {
    const selected = typeof value === "string" ? value.toUpperCase() : "";
    const options = [
      { key: "BETUL", label: "BETUL", icon: "✓", tone: "border-mint/40 bg-mint-light/50 text-mint-dark" },
      { key: "SALAH", label: "SALAH", icon: "✕", tone: "border-coral/40 bg-coral-light/50 text-coral-dark" },
    ] as const;
    return (
      <div className="mt-5 grid gap-3 sm:grid-cols-2" role="radiogroup" aria-label="Betul atau salah">
        {options.map((option) => {
          const active = selected === option.key;
          return (
            <button
              key={option.key}
              type="button"
              role="radio"
              aria-checked={active}
              disabled={disabled}
              onClick={() => {
                if (disabled) return;
                playClick();
                onChange(option.key);
              }}
              className={cn(
                "transition-soft flex items-center justify-center gap-3 rounded-2xl border-2 px-5 py-5 text-lg font-extrabold disabled:cursor-default",
                active
                  ? `${option.tone} shadow-md`
                  : "border-slate-200 bg-white text-slate-500 hover:border-forest/30 hover:bg-forest/5",
              )}
            >
              <span aria-hidden className="text-2xl">{option.icon}</span>
              {option.label}
            </button>
          );
        })}
      </div>
    );
  }

  if (type === "FILL_BLANK") {
    const selected = typeof value === "string" ? value : "";
    return (
      <div className="mt-5 space-y-4">
        <div className="rounded-2xl border border-slate-200 bg-slate-50/70 p-4 md:p-5">
          <SplitBlank sentence={question.question} answer={selected} />
        </div>

        <div>
          <p className="mb-2 text-[11px] font-extrabold uppercase tracking-[0.16em] text-forest/60">
            Kotak pilihan jawapan
          </p>
          <div className="flex flex-wrap gap-2">
            {(question.wordBank ?? []).map((word) => {
              const active = selected === word;
              return (
                <button
                  key={word}
                  type="button"
                  disabled={disabled}
                  onClick={() => {
                    if (disabled) return;
                    playClick();
                    onChange(active ? "" : word);
                  }}
                  className={cn(
                    "transition-soft rounded-full border-2 px-4 py-2 text-sm font-bold disabled:cursor-default",
                    active
                      ? "border-forest bg-forest text-white shadow-md shadow-forest/20"
                      : "border-slate-200 bg-white text-slate-600 hover:border-forest/40 hover:bg-forest/5 hover:text-forest",
                  )}
                >
                  {word}
                </button>
              );
            })}
          </div>
          {selected && (
            <button
              type="button"
              disabled={disabled}
              onClick={() => {
                playClick();
                onChange("");
              }}
              className="mt-3 text-xs font-bold text-slate-400 hover:text-coral-dark"
            >
              Kosongkan pilihan
            </button>
          )}
        </div>
      </div>
    );
  }

  if (type === "MATCHING") {
    const mapping = isMatchingAnswer(value) ? value : {};
    const leftItems = question.leftItems ?? [];
    const rightItems = question.rightItems ?? [];

    function setPair(leftKey: string, rightKey: string) {
      playClick();
      const next = { ...mapping };
      if (rightKey) next[leftKey] = rightKey;
      else delete next[leftKey];
      onChange(next);
    }

    return (
      <div className="mt-5 space-y-3">
        <div className="hidden items-center justify-between gap-4 px-1 text-[10px] font-extrabold uppercase tracking-[0.18em] text-slate-400 sm:flex">
          <span>Ruang A</span>
          <span>Ruang B</span>
        </div>
        {leftItems.map((left) => {
          const picked = mapping[left.key] ?? "";
          return (
            <div
              key={left.key}
              className="grid gap-2 rounded-2xl border border-slate-200 bg-white p-3 sm:grid-cols-[1fr_1fr] sm:items-center sm:gap-4 md:p-4"
            >
              <div className="flex items-start gap-2.5">
                <span className="mt-0.5 flex h-7 w-7 shrink-0 items-center justify-center rounded-lg bg-forest/10 text-xs font-extrabold text-forest">
                  {left.key}
                </span>
                <p className="text-sm leading-6 text-slate-700">{left.text}</p>
              </div>
              <label className="block">
                <span className="sr-only">Padanan untuk {left.text}</span>
                <select
                  disabled={disabled}
                  value={picked}
                  onChange={(event) => setPair(left.key, event.target.value)}
                  className={cn(
                    "transition-soft w-full rounded-xl border-2 bg-white px-3 py-2.5 text-sm font-semibold outline-none focus:border-forest/50",
                    picked ? "border-forest/30 text-forest" : "border-slate-200 text-slate-500",
                  )}
                >
                  <option value="">— Pilih padanan —</option>
                  {rightItems.map((right) => (
                    <option key={right.key} value={right.key}>
                      {right.key}. {right.text}
                    </option>
                  ))}
                </select>
              </label>
            </div>
          );
        })}
        <div className="flex flex-wrap items-center justify-between gap-2">
          <p className="text-[11px] font-medium text-slate-400">
            Padankan semua {leftItems.length} pasangan.
          </p>
          <button
            type="button"
            disabled={disabled}
            onClick={() => {
              playClick();
              onChange({});
            }}
            className="text-xs font-bold text-slate-400 hover:text-coral-dark"
          >
            Kosongkan padanan
          </button>
        </div>
      </div>
    );
  }

  // SUBJECTIVE
  const text = typeof value === "string" ? value : "";
  const words = text.trim() ? text.trim().split(/\s+/).length : 0;
  return (
    <div className="mt-5">
      <label htmlFor={`subjective-${question.id}`} className="sr-only">
        Jawapan anda
      </label>
      <textarea
        id={`subjective-${question.id}`}
        value={text}
        disabled={disabled}
        onChange={(event) => onChange(event.target.value)}
        rows={7}
        maxLength={4000}
        placeholder="Tulis jawapan anda di sini…"
        className="transition-soft w-full resize-y rounded-2xl border-2 border-slate-200 bg-white px-4 py-3 text-sm leading-7 text-slate-800 outline-none placeholder:text-slate-300 focus:border-forest/50 disabled:bg-slate-50"
      />
      <div className="mt-2 flex flex-wrap items-center justify-between gap-2 text-[11px] font-medium text-slate-400">
        <span>Jawapan ini akan disemak oleh guru.</span>
        <span>
          {words} patah perkataan · {text.length}/4000 aksara
        </span>
      </div>
      {question.maxPoints ? (
        <p className="mt-1 text-[11px] font-semibold text-sun-dark">
          Markah maksimum: {question.maxPoints}
        </p>
      ) : null}
    </div>
  );
}
