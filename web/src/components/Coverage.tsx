import type { Coverage } from "../api/types";

// Three numbers, and the third is the point. One bar, so the nesting is
// visible: retained is a subset of completed, which is a subset of enrolled.
export function CoverageBar({ coverage }: { coverage: Coverage }) {
  const { enrolled, completed, retained, sample_too_small, floor } = coverage;
  const width = (n: number) => (enrolled === 0 ? 0 : (n / enrolled) * 100);

  return (
    <div>
      <div className="flex items-end gap-5">
        <Figure label="Enrolled" value={enrolled} />
        <Arrow />
        <Figure label="Completed" value={completed} />
        <Arrow />
        <Figure label="Retained" value={retained} accent />
      </div>

      <div className="meter relative mt-3">
        <div className="absolute inset-y-0 left-0 rounded-full bg-slate-300 dark:bg-white/20"
             style={{ width: `${width(completed)}%` }} />
        <div className="absolute inset-y-0 left-0 rounded-full bg-gradient-to-r from-brand-400 to-brand-600"
             style={{ width: `${width(retained)}%` }} />
      </div>

      {/* A percentage over four people moves twenty-five points per person.
          Saying so is more useful than printing a figure that will swing. */}
      {sample_too_small ? (
        <p className="mt-2 text-[0.6875rem] muted">
          Too few people for a percentage — {enrolled} enrolled, and these are
          reported as rates only from {floor}.
        </p>
      ) : (
        <p className="mt-2 text-[0.6875rem] muted">
          <strong className="font-semibold text-brand-700 dark:text-brand-300">
            {coverage.retention_rate}%
          </strong>{" "}
          still hold it · {coverage.completion_rate}% finished it
        </p>
      )}
    </div>
  );
}

function Figure({ label, value, accent }: { label: string; value: number; accent?: boolean }) {
  return (
    <div>
      <p className={`text-xl font-semibold tabular-nums leading-none tracking-tight ${
        accent ? "text-brand-600 dark:text-brand-400" : ""
      }`}>
        {value}
      </p>
      <p className="mt-1 text-[0.625rem] font-medium uppercase tracking-[0.08em] muted">{label}</p>
    </div>
  );
}

function Arrow() {
  return (
    <svg className="mb-2 shrink-0 text-slate-300 dark:text-white/20" width="14" height="14"
         viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.5"
         strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
      <path d="m9 18 6-6-6-6" />
    </svg>
  );
}
