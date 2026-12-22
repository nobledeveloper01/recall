import { useMutation, useQuery, useQueryClient } from "@tanstack/react-query";
import { Link } from "react-router-dom";
import { api } from "../api/client";
import { CoverageBar } from "../components/Coverage";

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

  if (isLoading) return <p className="muted">Loading courses…</p>;

  return (
    <div className="space-y-3">
      <header>
        <h1 className="text-2xl font-semibold">Courses</h1>
        <p className="mt-1 text-sm muted">
          Enrolled, completed and retained are three different questions. The
          third one is answered again every day.
        </p>
      </header>

      {data?.courses.map((course) => (
        <article key={course.id} className="card p-5">
          <div className="flex flex-wrap items-start justify-between gap-3">
            <div className="min-w-0">
              <div className="flex items-center gap-2">
                <Link to={`/courses/${course.slug}`}
                      className="text-lg font-semibold hover:text-brand-600">
                  {course.title}
                </Link>
                {!course.published && (
                  <span className="rounded-full bg-slate-100 px-2 py-0.5 text-2xs muted dark:bg-slate-800">
                    Draft
                  </span>
                )}
              </div>
              {course.summary && (
                <p className="mt-1 max-w-prose text-sm leading-relaxed muted">{course.summary}</p>
              )}
              <p className="mt-1 text-2xs muted">{course.item_count} questions</p>
            </div>

            {course.me?.enrolled ? (
              <Standing me={course.me} />
            ) : (
              <button
                type="button"
                disabled={enrol.isPending}
                onClick={() => enrol.mutate(course.slug)}
                className="tap rounded-lg bg-brand-600 px-4 py-2 text-sm font-medium text-white hover:bg-brand-700 disabled:opacity-50"
              >
                Enrol
              </button>
            )}
          </div>

          <div className="mt-4 border-t border-slate-100 pt-3 dark:border-slate-800">
            <CoverageBar coverage={course.coverage} />
          </div>
        </article>
      ))}
    </div>
  );
}

function Standing({ me }: { me: NonNullable<import("../api/types").CourseSummary["me"]> }) {
  const holding = me.holding_ratio === null ? null : Math.round(me.holding_ratio * 100);

  return (
    <div className="text-right">
      <p className="text-sm font-medium">
        {me.retained ? "You are holding this" : me.completed ? "Needs catching up" : "In progress"}
      </p>
      {holding !== null && (
        <p className="text-2xs muted">{holding}% of your cards are current</p>
      )}
    </div>
  );
}
