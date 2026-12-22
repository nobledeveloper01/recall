# Recall — build plan

A learning platform that reports what people **still know**, not what they clicked.

Rails 8.1 API, React 19 frontend, PostgreSQL 16, run locally.
Second of three Rails projects. The first is Baseline (GRC); this one reuses its
conventions — tenant fencing, honest numbers, a tested domain — in a different
domain so the two do not read as the same project twice.

## The argument

Every LMS reports two numbers: how many people enrolled, and how many finished.
Both are counts of activity. Neither is a claim about whether anyone can still
do the thing a month later.

Recall reports three, and the third is the point:

| Number | What it counts |
|---|---|
| **Enrolled** | People who started the course |
| **Completed** | People who reached the end of the material |
| **Retained** | People who, on a scheduled check **after** finishing, could still answer |

The invariant is `enrolled >= completed >= retained`, and **retained falls on its
own**. It is not a badge that is awarded once. A person counted as retained today
drops out of that count when their next scheduled check comes due and goes
unanswered, or is answered wrong. Nobody has to mark anything stale; time does it.

This is the same shape as Baseline's implemented → evidenced → verifiable, applied
to a domain where the decay is the whole subject rather than an edge case.

## What the evidence actually says

The platform is built on spaced retrieval practice: recall attempts, spaced out,
beat re-reading. The support is real and it is also modest, and the product says
so rather than claiming a multiplier.

- Cepeda et al. (2006) reviewed 317 experiments on spaced versus massed study.
- A 2025 meta-analysis in mathematics found spacing at g = 0.28 and
  testing-over-restudy at g = 0.18 — small to medium.
- Spaced over massed retrieval has been placed at g = 0.74 after publication-bias
  correction, which is a corrected estimate, not a raw one.
- A study across nine STEM courses found a **non-significant** 1.50% gain, with a
  wide confidence interval.

So: the method is worth building, the effect is not dramatic, and it varies by
task and by how long you wait. Any screen that quotes a benefit cites which of
these it came from. There is **no claim anywhere in this product that Recall makes
anyone learn four times faster**, because nothing in the literature supports it.

What I could not find is credible data on how rarely corporate training actually
schedules retrieval. Vendors assert it. I am not going to repeat an unmeasured
claim, so the README does not say "most LMSes get this wrong" — it says what this
one does.

## Two things that are deliberately not columns

**Retention is computed, never stored.** Whether a person is retaining a course
depends on which checks are due *today* and how they answered the last ones. Stored
as a boolean, it would be wrong by the next morning — the same trap as Baseline's
evidence verdict. It is derived at read time from the review schedule.

**A percentage with a small denominator is not shown.** If four people have
answered, "75% retention" is noise dressed as a measurement. Below a floor the UI
shows the raw counts and says the sample is too small, rather than a percentage
that will swing twenty points when the fifth person answers. A number this product
cannot stand behind does not get displayed.

## The scheduler

SM-2 (the SuperMemo algorithm) — well documented, easy to explain in an interview,
and good enough. It is implemented behind a `Scheduler` interface with the
intervals as data, not magic numbers, so FSRS can replace it later without touching
the models. FSRS is the better modern choice and is noted as the upgrade path; it
is not the starting point because its parameter fitting needs a corpus this project
does not have yet.

## Domain

- `Organisation` — the tenant. Fenced the same way as Baseline, via a concern that
  raises rather than silently returning everything.
- `Course` → `Module` → `Lesson` — the material.
- `RetrievalItem` — a question attached to a lesson. The atom the schedule acts on.
- `Enrolment` — a person on a course.
- `ReviewSchedule` — one row per person per item: `next_due_at`, interval, ease.
- `ReviewAttempt` — answered when, correct or not. Append-only.
- `Cohort` — a group with a start date and a coach. Optional for a course, because
  self-paced and cohort-based both need to work.

## Phases

- **1 — Schema and domain models.** Tables, tenant fencing, the invariant enforced
  in the models, not just hoped for.
- **2 — The scheduler.** SM-2 behind an interface. Heavily unit-tested: this is
  the part that is genuinely easy to get subtly wrong.
- **3 — Auth and roles.** Learner, coach, administrator. Reuse Baseline's token
  approach including the password-change revocation.
- **4 — API.** Courses, enrolment, the daily queue, answering, the three numbers.
- **5 — The daily queue.** The query that finds what is due, index-backed, plus the
  job that advances schedules. Measured, not assumed.
- **6 — React frontend.** The review session screen is the product; everything else
  supports it.
- **7 — Azure.** ~~App Service or Container Apps, Azure Database for PostgreSQL,
  Blob Storage for lesson media.~~ **Dropped on 2026-12-22.** Hosting costs money
  and proves a different thing from the one this project is arguing. The quick
  start runs everything locally.
- **8 — README and decision record**, in the portfolio's house layout.

## Definition of done

- The three numbers are correct, and `retained` demonstrably falls when a check
  goes unanswered — proven by a test that moves the clock, not by assertion.
- The scheduler has unit tests covering the intervals, the lapse path, and the
  boundaries.
- Small samples are suppressed, and there is a test that a 3-person course shows
  counts rather than a percentage.
- Tenant isolation is tested, including the cross-tenant read that should raise.
- rubocop clean, brakeman 0 warnings, frontend typechecks and builds.

## Not in scope

Video hosting and transcoding, payments, a mobile app, SCORM/xAPI import,
discussion forums, live classes. Each is a product on its own, and none of them
tests the argument.
