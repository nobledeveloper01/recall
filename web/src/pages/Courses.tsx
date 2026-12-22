import { useMutation, useQuery, useQueryClient } from "@tanstack/react-query";
import { Link } from "react-router-dom";
import { api } from "../api/client";
import { CoverageBar } from "../components/Coverage";
import type { CourseSummary } from "../api/types";

export default function Courses() {
  const client = useQueryClient();
  const { data, isLoading } = useQuery({ queryKey: ["courses"], queryFn: api.courses });

  const enrol = useMutation({
    mutationFn: api.enrol,
    onSuccess: () => {
      client.invalidateQueries({ queryKey: ["courses"] });
      client.invalidateQueries({ queryKey: ["queue"] });
    },
  });

  if (isLoading) {
    return (
      <div className="space-y-4">
        <div className="h-16 animate-pulse rounded-[14px] bg-slate-200/60 dark:bg-white/5" />
        <div className="h-44 animate-pulse rounded-[14px] bg-slate-200/60 dark:bg-white/5" />
      </div>
    );
  }

  return (
    <div className="space-y-5">
      <header>
        <h1 className="text-2xl font-semibold tracking-tight">Courses</h1>
        <p className="mt-1.5 max-w-2xl text-sm leading-relaxed muted">
          Enrolled, completed and retained are three different questions. The
          third one is answered again every day, and nobody has to file anything
          for it to change.
        </p>
      </header>

      <div className="grid gap-4">
        {data?.courses.map((course) => (
          <article key={course.id} className="card p-5 transition-shadow hover:shadow-md">
            <div className="flex flex-wrap items-start justify-between gap-4">
              <div className="min-w-0 flex-1">
                <div className="flex flex-wrap items-center gap-2">
                  <Link to={`/courses/${course.slug}`}
                        className="text-base font-semibold tracking-tight transition-colors hover:text-brand-600 dark:hover:text-brand-400">
                    {course.title}
                  </Link>
                  {!course.published && <span className="badge-neutral">Draft</span>}
                </div>
                {course.summary && (
                  <p className="mt-1.5 max-w-prose text-sm leading-relaxed muted">{course.summary}</p>
                )}
                <p className="mt-2 text-[0.6875rem] muted">
                  {course.item_count} {course.item_count === 1 ? "question" : "questions"}
                </p>
              </div>

              <div className="shrink-0">
                {course.me?.enrolled ? (
                  <Standing me={course.me} />
                ) : (
                  <button type="button" disabled={enrol.isPending}
                          onClick={() => enrol.mutate(course.slug)}
                          className="btn-primary">
                    {enrol.isPending ? "Enrolling…" : "Enrol"}
                  </button>
                )}
              </div>
            </div>

            <div className="mt-5 border-t border-slate-200/70 pt-4 dark:border-white/10">
              <CoverageBar coverage={course.coverage} />
            </div>
          </article>
        ))}
      </div>
    </div>
  );
}

function Standing({ me }: { me: NonNullable<CourseSummary["me"]> }) {
  const holding = me.holding_ratio === null ? null : Math.round(me.holding_ratio * 100);

  const state = me.retained
    ? { label: "You are holding this", cls: "badge-ok" }
    : me.completed
      ? { label: "Needs catching up", cls: "badge-warn" }
      : { label: "In progress", cls: "badge-new" };

  return (
    <div className="text-right">
      <span className={state.cls}>{state.label}</span>
      {holding !== null && (
        <div className="mt-2 w-32">
          <div className="meter">
            <div className={`h-full rounded-full ${
              me.retained ? "bg-gradient-to-r from-emerald-400 to-emerald-600"
                          : "bg-gradient-to-r from-amber-400 to-amber-500"}`}
                 style={{ width: `${holding}%` }} />
          </div>
          <p className="mt-1 text-[0.625rem] muted">{holding}% of your cards current</p>
        </div>
      )}
    </div>
  );
}
