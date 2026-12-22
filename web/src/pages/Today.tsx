import { useEffect, useState } from "react";
import { useMutation, useQuery, useQueryClient } from "@tanstack/react-query";
import { api } from "../api/client";
import type { AnswerResult, Card } from "../api/types";

// SM-2 takes a 0-5 self-rating. Learners get three buttons, because asking
// somebody to tell six grades of their own recall apart is asking them to
// measure something they cannot feel. These three map onto the grades the
// algorithm actually behaves differently for.
const VERDICTS = [
  { grade: 1, label: "Forgot", hint: "Comes back tomorrow",
    classes: "border-rose-300 text-rose-700 hover:bg-rose-50 dark:border-rose-900 dark:text-rose-300 dark:hover:bg-rose-950" },
  { grade: 3, label: "Hard", hint: "Shorter gap next time",
    classes: "border-amber-300 text-amber-700 hover:bg-amber-50 dark:border-amber-900 dark:text-amber-300 dark:hover:bg-amber-950" },
  { grade: 5, label: "Easy", hint: "Longer gap next time",
    classes: "border-emerald-300 text-emerald-700 hover:bg-emerald-50 dark:border-emerald-900 dark:text-emerald-300 dark:hover:bg-emerald-950" },
] as const;

export default function Today() {
  const client = useQueryClient();
  const { data, isLoading } = useQuery({ queryKey: ["queue"], queryFn: api.queue });

  const [index, setIndex] = useState(0);
  const [revealed, setRevealed] = useState(false);
  const [lastResult, setLastResult] = useState<AnswerResult | null>(null);

  // Due before fresh: something already overdue matters more than something
  // never seen, and mixing them would bury the overdue work.
  const cards: Card[] = [...(data?.due ?? []), ...(data?.fresh ?? [])];
  const card = cards[index];
  const finished = !isLoading && cards.length > 0 && index >= cards.length;

  const answer = useMutation({
    mutationFn: ({ id, grade }: { id: number; grade: number }) => api.answer(id, grade),
    onSuccess: (result) => {
      setLastResult(result);
      setRevealed(false);
      setIndex((i) => i + 1);
    },
  });

  // Space reveals, then 1/2/3 grade. The whole session is reachable without
  // moving a hand to the mouse, which is what makes a daily habit survivable.
  useEffect(() => {
    const onKey = (event: KeyboardEvent) => {
      if (!card || answer.isPending) return;
      if (!revealed && (event.key === " " || event.key === "Enter")) {
        event.preventDefault();
        setRevealed(true);
        return;
      }
      if (!revealed) return;
      const verdict = VERDICTS[Number(event.key) - 1];
      if (verdict) answer.mutate({ id: card.id, grade: verdict.grade });
    };
    window.addEventListener("keydown", onKey);
    return () => window.removeEventListener("keydown", onKey);
  }, [card, revealed, answer]);

  if (isLoading) return <p className="muted">Loading today…</p>;

  if (cards.length === 0) {
    return (
      <Done
        title="Nothing due today"
        body="Everything you have learned is still inside its interval. Come back tomorrow — answering early does not help, and the gap is the part that works."
        onRefresh={() => client.invalidateQueries({ queryKey: ["queue"] })}
      />
    );
  }

  if (finished) {
    return (
      <Done
        title="Done for today"
        body={`You answered ${cards.length} ${cards.length === 1 ? "card" : "cards"}. They are scheduled to come back at their own pace.`}
        onRefresh={() => {
          client.invalidateQueries({ queryKey: ["queue"] });
          client.invalidateQueries({ queryKey: ["courses"] });
          setIndex(0);
          setLastResult(null);
        }}
      />
    );
  }

  return (
    <div className="mx-auto max-w-2xl">
      <Progress done={index} total={cards.length} overdue={data?.counts.overdue ?? 0} />

      <article className="card mt-4 p-6">
        <div className="flex items-center justify-between gap-3">
          <p className="text-2xs uppercase tracking-wider muted">{card.lesson.title}</p>
          {card.history === null
            ? <Tag tone="new">New</Tag>
            : card.history.overdue
              ? <Tag tone="overdue">Overdue</Tag>
              : <Tag tone="due">Seen {card.history.repetitions}×</Tag>}
        </div>

        <h2 className="mt-3 text-xl font-semibold leading-snug">{card.prompt}</h2>

        {revealed ? (
          <div className="mt-5 rounded-lg bg-brand-50 p-4 text-base leading-relaxed dark:bg-brand-900/30">
            {card.answer}
          </div>
        ) : (
          <p className="mt-5 text-sm muted">
            Answer it in your head first. Checking before you have tried is
            re-reading, and re-reading is the thing this is built to replace.
          </p>
        )}

        {!revealed ? (
          <button
            type="button"
            onClick={() => setRevealed(true)}
            className="tap mt-6 w-full rounded-lg bg-brand-600 px-4 py-2.5 text-base font-medium text-white hover:bg-brand-700"
          >
            Show answer <kbd className="ml-1 hidden text-xs opacity-70 sm:inline">space</kbd>
          </button>
        ) : (
          <div className="mt-6 grid grid-cols-3 gap-2">
            {VERDICTS.map((verdict, position) => (
              <button
                key={verdict.grade}
                type="button"
                disabled={answer.isPending}
                onClick={() => answer.mutate({ id: card.id, grade: verdict.grade })}
                className={`tap rounded-lg border px-2 py-2 disabled:opacity-50 ${verdict.classes}`}
              >
                <span className="block text-base font-medium">{verdict.label}</span>
                <span className="block text-2xs opacity-75">{verdict.hint}</span>
                <kbd className="mt-0.5 hidden text-2xs opacity-60 sm:block">{position + 1}</kbd>
              </button>
            ))}
          </div>
        )}
      </article>

      {lastResult && index > 0 && (
        <p className="mt-3 text-center text-xs muted">
          Last card: {lastResult.correct ? "right" : "wrong"} — back in{" "}
          {lastResult.interval_days} {lastResult.interval_days === 1 ? "day" : "days"}.
        </p>
      )}
    </div>
  );
}

function Progress({ done, total, overdue }: { done: number; total: number; overdue: number }) {
  return (
    <div>
      <div className="flex items-baseline justify-between text-xs muted">
        <span>{done} of {total}</span>
        {overdue > 0 && <span className="text-amber-600 dark:text-amber-400">{overdue} overdue</span>}
      </div>
      <div className="mt-1.5 h-1 overflow-hidden rounded-full bg-slate-200 dark:bg-slate-800">
        <div
          className="h-full rounded-full bg-brand-500 transition-[width] duration-300"
          style={{ width: `${total === 0 ? 0 : (done / total) * 100}%` }}
        />
      </div>
    </div>
  );
}

function Tag({ tone, children }: { tone: "new" | "due" | "overdue"; children: React.ReactNode }) {
  const tones = {
    new: "bg-brand-100 text-brand-800 dark:bg-brand-900 dark:text-brand-200",
    due: "bg-slate-100 text-slate-600 dark:bg-slate-800 dark:text-slate-300",
    overdue: "bg-amber-100 text-amber-800 dark:bg-amber-900 dark:text-amber-200",
  };
  return <span className={`rounded-full px-2 py-0.5 text-2xs font-medium ${tones[tone]}`}>{children}</span>;
}

function Done({ title, body, onRefresh }: { title: string; body: string; onRefresh: () => void }) {
  return (
    <div className="mx-auto max-w-lg text-center">
      <div className="card p-8">
        <h2 className="text-xl font-semibold">{title}</h2>
        <p className="mt-2 text-sm leading-relaxed muted">{body}</p>
        <button
          type="button"
          onClick={onRefresh}
          className="tap mt-5 rounded-lg border border-slate-300 px-4 py-2 text-sm hover:bg-slate-50 dark:border-slate-700 dark:hover:bg-slate-800"
        >
          Check again
        </button>
      </div>
    </div>
  );
}
