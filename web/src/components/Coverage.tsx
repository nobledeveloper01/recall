import type { Coverage } from "../api/types";

// Three numbers, and the third is the point. Rendered as a single bar so the
// relationship between them is visible: retained is always a subset of
// completed, which is always a subset of enrolled.
export function CoverageBar({ coverage }: { coverage: Coverage }) {
  const { enrolled, completed, retained, sample_too_small, floor } = coverage;
  const width = (n: number) => (enrolled === 0 ? 0 : (n / enrolled) * 100);

  return (
    <div>
      <div className="flex items-baseline gap-4 text-sm">
        <Figure label="Enrolled" value={enrolled} />
        <Figure label="Completed" value={completed} />
        <Figure label="Retained" value={retained} tone="brand" />
      </div>

      <div className="relative mt-2 h-1.5 overflow-hidden rounded-full bg-slate-200 dark:bg-slate-800">
        <div className="absolute inset-y-0 left-0 bg-slate-400 dark:bg-slate-600"
             style={{ width: `${width(completed)}%` }} />
        <div className="absolute inset-y-0 left-0 bg-brand-500"
             style={{ width: `${width(retained)}%` }} />
      </div>

      {/* A percentage over four people moves twenty-five points per person.
          Saying so is more useful than printing a figure that will swing. */}
      {sample_too_small ? (
        <p className="mt-1.5 text-2xs muted">
          Too few people for a percentage — {enrolled} enrolled, and these are
          reported as rates only from {floor}.
        </p>
      ) : (
        <p className="mt-1.5 text-2xs muted">
          {coverage.retention_rate}% still hold it; {coverage.completion_rate}% finished it.
        </p>
      )}
    </div>
  );
}

function Figure({ label, value, tone }: { label: string; value: number; tone?: "brand" }) {
  return (
    <div>
      <span className={`text-lg font-semibold tabular-nums ${tone === "brand" ? "text-brand-600 dark:text-brand-400" : ""}`}>
        {value}
      </span>
      <span className="ml-1 text-2xs uppercase tracking-wider muted">{label}</span>
    </div>
  );
}
