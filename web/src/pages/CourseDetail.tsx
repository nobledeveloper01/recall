import { useMutation, useQuery, useQueryClient } from "@tanstack/react-query";
import { Link, useParams } from "react-router-dom";
import { api } from "../api/client";
import { CoverageBar } from "../components/Coverage";
import type { Unit } from "../api/types";

export default function CourseDetail() {
  const { slug = "" } = useParams();
  const client = useQueryClient();

  const { data, isLoading, isError } = useQuery({
    queryKey: ["course", slug],
    queryFn: () => api.course(slug),
  });

  const enrol = useMutation({
    mutationFn: () => api.enrol(slug),
    onSuccess: () => {
      client.invalidateQueries({ queryKey: ["course", slug] });
      client.invalidateQueries({ queryKey: ["courses"] });
      client.invalidateQueries({ queryKey: ["queue"] });
    },
  });

  if (isLoading) {
    return (
      <div className="space-y-4">
        <div className="h-40 animate-pulse rounded-[14px] bg-slate-200/60 dark:bg-white/5" />
        <div className="h-52 animate-pulse rounded-[14px] bg-slate-200/60 dark:bg-white/5" />
      </div>
    );
  }

  if (isError || !data) {
    return (
      <div className="card p-10 text-center">
        <h1 className="text-lg font-semibold">Not available</h1>
        <p className="mx-auto mt-2 max-w-sm text-sm leading-relaxed muted">
          That course either does not exist or is not published to you. Drafts
          are visible to administrators only.
        </p>
        <Link to="/courses" className="btn-ghost mt-6">Back to courses</Link>
      </div>
    );
  }

  const course = data.course;
  const lessons = course.units.reduce((n, u) => n + u.lessons.length, 0);

  return (
    <div className="space-y-5">
      <Link to="/courses"
            className="inline-flex items-center gap-1.5 text-xs muted transition-colors hover:text-brand-600 dark:hover:text-brand-400">
        <svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor"
             strokeWidth="2.5" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
          <path d="m15 18-6-6 6-6" />
        </svg>
        All courses
      </Link>

      <header className="card p-6">
        <div className="flex flex-wrap items-start justify-between gap-4">
          <div className="min-w-0 flex-1">
            <div className="flex flex-wrap items-center gap-2">
              <h1 className="text-2xl font-semibold tracking-tight">{course.title}</h1>
              {!course.published && <span className="badge-neutral">Draft</span>}
            </div>
            {course.summary && (
              <p className="mt-2 max-w-prose text-sm leading-relaxed muted">{course.summary}</p>
            )}
            <div className="mt-3 flex flex-wrap items-center gap-x-3 gap-y-1 text-[0.6875rem] muted">
              <span>{course.units.length} {course.units.length === 1 ? "unit" : "units"}</span>
              <Dot />
              <span>{lessons} {lessons === 1 ? "lesson" : "lessons"}</span>
              <Dot />
              <span>{course.item_count} {course.item_count === 1 ? "question" : "questions"}</span>
            </div>
          </div>

          {!course.me?.enrolled && (
            <button type="button" disabled={enrol.isPending}
                    onClick={() => enrol.mutate()} className="btn-primary shrink-0">
              {enrol.isPending ? "Enrolling…" : "Enrol"}
            </button>
          )}
        </div>

        <div className="mt-6 border-t border-slate-200/70 pt-5 dark:border-white/10">
          <CoverageBar coverage={course.coverage} />
        </div>
      </header>

      {course.units.length === 0 ? (
        <div className="card p-10 text-center">
          <p className="text-sm muted">This course has no material yet.</p>
        </div>
      ) : (
        <div className="space-y-4">
          {course.units.map((unit, position) => (
            <UnitSection key={unit.id} unit={unit} position={position} />
          ))}
        </div>
      )}
    </div>
  );
}

function UnitSection({ unit, position }: { unit: Unit; position: number }) {
  const questions = unit.lessons.reduce((n, l) => n + l.item_count, 0);

  return (
    <section className="card overflow-hidden">
      <div className="flex items-center gap-3 border-b border-slate-200/70 bg-slate-50/60 px-5 py-3.5 dark:border-white/10 dark:bg-white/[0.02]">
        <span className="grid h-7 w-7 shrink-0 place-items-center rounded-lg bg-gradient-to-br from-brand-400 to-brand-600 text-xs font-semibold text-white">
          {position + 1}
        </span>
        <h2 className="min-w-0 flex-1 truncate text-[0.9375rem] font-semibold tracking-tight">
          {unit.title}
        </h2>
        <span className="shrink-0 text-[0.6875rem] muted">
          {questions} {questions === 1 ? "question" : "questions"}
        </span>
      </div>

      <ul className="divide-y divide-slate-200/70 dark:divide-white/10">
        {unit.lessons.map((lesson) => (
          <li key={lesson.id} className="px-5 py-4">
            <div className="flex items-baseline justify-between gap-3">
              <h3 className="text-sm font-medium">{lesson.title}</h3>
              <span className="shrink-0 text-[0.6875rem] muted">
                {lesson.item_count} {lesson.item_count === 1 ? "question" : "questions"}
              </span>
            </div>
            {lesson.body && (
              <p className="mt-1.5 max-w-prose text-sm leading-relaxed muted">{lesson.body}</p>
            )}
          </li>
        ))}
      </ul>
    </section>
  );
}

function Dot() {
  return <span className="text-slate-300 dark:text-white/20">·</span>;
}
