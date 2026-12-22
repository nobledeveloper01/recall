import { useQuery } from "@tanstack/react-query";
import { Link, useParams } from "react-router-dom";
import { api } from "../api/client";
import { CoverageBar } from "../components/Coverage";

export default function CourseDetail() {
  const { slug = "" } = useParams();
  const { data, isLoading, isError } = useQuery({
    queryKey: ["course", slug],
    queryFn: () => api.course(slug),
  });

  if (isLoading) return <p className="muted">Loading…</p>;
  if (isError || !data) return <p className="muted">That course is not available to you.</p>;

  const course = data.course;

  return (
    <div className="space-y-4">
      <Link to="/courses" className="text-xs muted hover:text-brand-600">← All courses</Link>

      <header className="card p-5">
        <h1 className="text-2xl font-semibold">{course.title}</h1>
        {course.summary && <p className="mt-1 max-w-prose text-sm leading-relaxed muted">{course.summary}</p>}
        <div className="mt-4 border-t border-slate-100 pt-3 dark:border-slate-800">
          <CoverageBar coverage={course.coverage} />
        </div>
      </header>

      {course.units.map((unit) => (
        <section key={unit.id} className="card p-5">
          <h2 className="text-lg font-semibold">{unit.title}</h2>
          <ul className="mt-3 divide-y divide-slate-100 dark:divide-slate-800">
            {unit.lessons.map((lesson) => (
              <li key={lesson.id} className="py-3">
                <div className="flex items-baseline justify-between gap-3">
                  <h3 className="text-base font-medium">{lesson.title}</h3>
                  <span className="shrink-0 text-2xs muted">
                    {lesson.item_count} {lesson.item_count === 1 ? "question" : "questions"}
                  </span>
                </div>
                {lesson.body && (
                  <p className="mt-1 max-w-prose text-sm leading-relaxed muted">{lesson.body}</p>
                )}
              </li>
            ))}
          </ul>
        </section>
      ))}
    </div>
  );
}
