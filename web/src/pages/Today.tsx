import { useEffect, useState } from "react";
import { useMutation, useQuery, useQueryClient } from "@tanstack/react-query";
import { Link } from "react-router-dom";
import { api } from "../api/client";
import type { AnswerResult, Card, Queue } from "../api/types";

// SM-2 takes a 0-5 self-rating. Learners get three, because asking somebody to
// tell six grades of their own recall apart is asking them to measure something
// they cannot feel. These map onto the grades the algorithm treats differently.
const VERDICTS = [
  { grade: 1, label: "Forgot", hint: "Back tomorrow",
    classes: "border-rose-200 bg-rose-50/60 text-rose-700 hover:border-rose-300 hover:bg-rose-50 dark:border-rose-500/25 dark:bg-rose-500/10 dark:text-rose-300 dark:hover:bg-rose-500/20" },
  { grade: 3, label: "Hard", hint: "Shorter gap",
    classes: "border-amber-200 bg-amber-50/60 text-amber-700 hover:border-amber-300 hover:bg-amber-50 dark:border-amber-500/25 dark:bg-amber-500/10 dark:text-amber-300 dark:hover:bg-amber-500/20" },
  { grade: 5, label: "Easy", hint: "Longer gap",
    classes: "border-emerald-200 bg-emerald-50/60 text-emerald-700 hover:border-emerald-300 hover:bg-emerald-50 dark:border-emerald-500/25 dark:bg-emerald-500/10 dark:text-emerald-300 dark:hover:bg-emerald-500/20" },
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

  // The whole session is reachable without moving a hand to the mouse, which
  // is what makes a daily habit survivable.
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

  if (isLoading) {
    return (
      <div className="mx-auto max-w-2xl">
        <div className="h-20 animate-pulse rounded-[14px] bg-slate-200/60 dark:bg-white/5" />
        <div className="mt-4 h-64 animate-pulse rounded-[14px] bg-slate-200/60 dark:bg-white/5" />
      </div>
    );
  }

  const counts = data?.counts;

  return (
    <div className="mx-auto max-w-2xl space-y-5">
      <Stats counts={counts} done={Math.min(index, cards.length)} total={cards.length} />

      {cards.length === 0 ? (
        <Done
          title="Nothing due today"
          body="Everything you have learned is still inside its interval. Come back tomorrow — answering early does not help, and the gap is the part that works."
          onRefresh={() => client.invalidateQueries({ queryKey: ["queue"] })}
        />
      ) : finished ? (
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
      ) : (
        <>
          <article key={card.id} className="review-card animate-[var(--animate-reveal)] p-7">
            <div className="flex items-center justify-between gap-3">
              <p className="min-w-0 truncate text-[0.6875rem] font-medium uppercase tracking-[0.08em] muted">
                {card.lesson.title}
              </p>
              {card.history === null ? (
                <span className="badge-new shrink-0">New</span>
              ) : card.history.overdue ? (
                <span className="badge-warn shrink-0 whitespace-nowrap">
                  Overdue by {overdueDays(card)} {overdueDays(card) === 1 ? "day" : "days"}
                </span>
              ) : (
                <span className="badge-neutral shrink-0">Seen {card.history.repetitions}×</span>
              )}
            </div>

            <h2 className="mt-4 text-[1.375rem] font-semibold leading-snug tracking-tight">
              {card.prompt}
            </h2>

            {revealed ? (
              <div className="mt-6 animate-[var(--animate-reveal)] rounded-xl border border-brand-200/70 bg-gradient-to-br from-brand-50 to-brand-100/40 p-5 dark:border-brand-500/20 dark:from-brand-500/10 dark:to-brand-500/5">
                <p className="text-[0.625rem] font-semibold uppercase tracking-[0.1em] text-brand-700 dark:text-brand-300">
                  Answer
                </p>
                <p className="mt-1.5 text-[0.9375rem] leading-relaxed text-slate-800 dark:text-slate-100">
                  {card.answer}
                </p>
              </div>
            ) : (
              <p className="mt-5 max-w-prose text-sm leading-relaxed muted">
                Answer it in your head first. Checking before you have tried is
                re-reading, and re-reading is the thing this is built to replace.
              </p>
            )}

            {!revealed ? (
              <button type="button" onClick={() => setRevealed(true)}
                      className="btn-primary mt-7 w-full">
                Show answer
                <kbd className="ml-1 hidden rounded border border-white/25 px-1.5 py-0.5 text-[0.625rem] font-normal opacity-80 sm:inline">
                  space
                </kbd>
              </button>
            ) : (
              <div className="mt-7">
                <p className="mb-2.5 text-center text-xs muted">How did that go?</p>
                <div className="grid grid-cols-3 gap-2.5">
                  {VERDICTS.map((verdict, position) => (
                    <button
                      key={verdict.grade}
                      type="button"
                      disabled={answer.isPending}
                      onClick={() => answer.mutate({ id: card.id, grade: verdict.grade })}
                      className={`grade-btn ${verdict.classes}`}
                    >
                      <span className="text-[0.9375rem] font-semibold">{verdict.label}</span>
                      <span className="mt-0.5 text-[0.6875rem] opacity-80">{verdict.hint}</span>
                      <kbd className="mt-1.5 hidden rounded border border-current/25 px-1.5 text-[0.625rem] opacity-60 sm:inline">
                        {position + 1}
                      </kbd>
                    </button>
                  ))}
                </div>
              </div>
            )}
          </article>

          {lastResult && index > 0 && (
            <p className="text-center text-xs muted">
              <span className={lastResult.correct ? "text-emerald-600 dark:text-emerald-400" : "text-rose-600 dark:text-rose-400"}>
                {lastResult.correct ? "Right" : "Wrong"}
              </span>
              {" — that card returns in "}
              <strong className="font-medium text-slate-700 dark:text-slate-200">
                {lastResult.interval_days} {lastResult.interval_days === 1 ? "day" : "days"}
              </strong>.
            </p>
          )}
        </>
      )}
    </div>
  );
}

function overdueDays(card: Card) {
  if (!card.history) return 0;
  const due = new Date(card.history.due_on).getTime();
  return Math.max(1, Math.round((Date.now() - due) / 86_400_000));
}

function Stats({ counts, done, total }: {
  counts: Queue["counts"] | undefined; done: number; total: number;
}) {
  const pct = total === 0 ? 0 : (done / total) * 100;

  return (
    <section>
      <div className="grid grid-cols-3 gap-3">
        <Tile value={counts?.due ?? 0} label="Due today" />
        <Tile value={counts?.overdue ?? 0} label="Overdue" tone={counts?.overdue ? "warn" : undefined} />
        <Tile value={counts?.fresh_remaining ?? 0} label="New waiting"
              note={counts ? `${counts.fresh_cap}/day cap` : undefined} />
      </div>

      {total > 0 && (
        <div className="mt-4">
          <div className="flex items-baseline justify-between text-xs">
            <span className="muted">{done} of {total} answered</span>
            <span className="font-medium tabular-nums muted">{Math.round(pct)}%</span>
          </div>
          <div className="meter mt-1.5">
            <div className="h-full rounded-full bg-gradient-to-r from-brand-400 to-brand-600 transition-[width] duration-500"
                 style={{ width: `${pct}%` }} />
          </div>
        </div>
      )}
    </section>
  );
}

function Tile({ value, label, note, tone }: {
  value: number; label: string; note?: string; tone?: "warn";
}) {
  return (
    <div className="tile">
      <p className={`text-2xl font-semibold tabular-nums tracking-tight ${
        tone === "warn" && value > 0 ? "text-amber-600 dark:text-amber-400" : ""
      }`}>
        {value}
      </p>
      <p className="mt-0.5 text-xs font-medium">{label}</p>
      {note && <p className="text-[0.6875rem] muted">{note}</p>}
    </div>
  );
}

function Done({ title, body, onRefresh }: { title: string; body: string; onRefresh: () => void }) {
  return (
    <div className="card animate-[var(--animate-reveal)] p-10 text-center">
      <div className="mx-auto grid h-12 w-12 place-items-center rounded-full bg-gradient-to-br from-brand-400 to-brand-600 text-white shadow-sm">
        <svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor"
             strokeWidth="2.5" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
          <path d="M20 6 9 17l-5-5" />
        </svg>
      </div>
      <h2 className="mt-4 text-lg font-semibold">{title}</h2>
      <p className="mx-auto mt-2 max-w-sm text-sm leading-relaxed muted">{body}</p>
      <div className="mt-6 flex items-center justify-center gap-2.5">
        <button type="button" onClick={onRefresh} className="btn-ghost">Check again</button>
        <Link to="/courses" className="btn-primary">Browse courses</Link>
      </div>
    </div>
  );
}
