# Recall

**Course platforms report how many people finished. Recall reports how many
people still know it — and lets that number fall on its own when they stop.**

Recall is a spaced-repetition learning platform for small professional firms:
compliance training, onboarding, internal certification. A Rails 8.1 API with a
React 19 front end, built around one idea that most learning tools avoid,
because it is the number that makes a vendor look worst.

Completion is a claim about the past. Somebody clicked through the material. It
is permanently true once it happens, which is exactly why it is the number every
platform shows you. Retention is a claim about today, and today keeps arriving.
Somebody who finished a course in March and has answered nothing since is still
*completed* in March's sense and is no longer holding anything. Recall says so,
without anybody filing a report.

## Contents

- [The three numbers](#the-three-numbers)
- [What the evidence actually says](#what-the-evidence-actually-says)
- [The scheduler](#the-scheduler)
- [The daily queue](#the-daily-queue)
- [Two things that are deliberately not
  columns](#two-things-that-are-deliberately-not-columns)
- [Tenancy](#tenancy)
- [The API](#the-api)
- [Running it](#running-it)
- [The demo data](#the-demo-data)
- [What the tests cover](#what-the-tests-cover)
- [What I measured](#what-i-measured)
- [What is not here](#what-is-not-here)

## The three numbers

Every course reports three figures, and the relationship between them is an
invariant the code relies on:

```
enrolled  >=  completed  >=  retained
```

- **Enrolled** — signed up for the course.
- **Completed** — has seen every question in it at least once. Finishing the
  material.
- **Retained** — every one of their cards is both passed and inside its
  interval, as of today.

The gap between the second and third is the product. A firm with 40 completed
and 9 retained has not trained 40 people; it has trained 9 and generated 31
certificates. Nobody has to notice this, mark anything stale, or run a report.
The third number falls by itself as time passes, because it is computed against
today's date rather than stored.

Percentages are withheld below five people. Over four learners, one person
moving changes the rate by twenty-five points, and a figure that swings that
hard is worse than no figure. Below the floor the API returns `null` for the
rates, sets `sample_too_small`, and the interface prints the counts and the
reason instead.

## What the evidence actually says

Spacing and retrieval practice are real effects with a long record, and they are
smaller than the marketing around them suggests. Recall is built on them anyway,
and it is worth being straight about the size:

- Cepeda and colleagues (2006) reviewed **317 experiments** on distributed
  practice. The effect is robust and well replicated.
- A 2025 meta-analysis in mathematics education found **g = 0.28** for spacing
  and **g = 0.18** for testing over restudy. Real, modest.
- Spaced over massed retrieval practice sits around **g = 0.74** after
  correcting for publication bias — the strongest result in the area.
- A study across nine STEM courses found a **1.50% improvement that was not
  statistically significant**.

So: a worthwhile effect under good conditions, not a transformation. I looked
for the familiar claim that completion rates are meaningless and found it traced
back to vendor blogs rather than studies, so the product does not rest on it.
What it rests on is narrower and defensible — completion and retention are
different measurements, and showing only the first is a choice that happens to
flatter whoever is selling.

## The scheduler

The algorithm is **SM-2** (Woźniak, 1987), the one behind SuperMemo and later
Anki. It is old, simple enough to read in one sitting, and well understood:

- The first interval is 1 day, the second is 6, and after that it is the
  previous interval multiplied by the item's ease factor.
- Ease starts at 2.5 and moves with each answer: `EF' = EF + (0.1 - (5-q)(0.08 +
  (5-q)0.02))`, floored at **1.3** so a hard item cannot collapse to a permanent
  daily card.
- Grades run 0–5 and a pass is 3 or better. Failing resets the repetition count
  — you start the ladder again.

One ordering detail matters and is easy to get wrong: **the new interval is
computed from the ease the item arrived with, and the ease is updated
afterwards.** I had it the other way round at first. The tests were written from
the published algorithm's own worked numbers rather than from my implementation,
which is why the bug surfaced instead of being enshrined.

Learners never see a 0–5 scale. They get three buttons — *Forgot*, *Hard*,
*Easy* — mapping to 1, 3 and 5. Asking somebody to distinguish six grades of
their own recall is asking them to measure something they cannot feel.

`Scheduler` is an interface with one implementation. FSRS is the obvious upgrade
and would slot in behind the same call.

## The daily queue

One screen does the work, and every learner hits it on every visit. It serves
two kinds of card and keeps them apart:

- **Due** — seen before, and the schedule says now. Ordered by due date, so the
  most overdue comes first.
- **Fresh** — never seen. Capped at **10 a day**.

The cap is the part that matters. Without it, enrolling drops four hundred
questions on somebody at once; they answer forty, and the other three hundred
and sixty come back as a wall of overdue reviews a week later. That is the
difference between a schedule and a backlog. Due cards are capped at 60 per
session for the same reason.

The answer travels with the card rather than arriving after the grade. The loop
is reveal, compare, then rate yourself — withholding the answer until after the
rating would mean rating a recall you had not checked. There is nothing to
protect by hiding it: the grade is self-reported, so a learner who looks early
is only cheating their own schedule. Retrieval practice assumes an honest
participant. An exam does not, and an exam is a different product.

## Two things that are deliberately not columns

**Retention.** It depends on today's date. A stored `retained` boolean is
correct the moment it is written and wrong by the next morning, and nothing in
the system would know. It is derived from the review schedule on every read:
every card passed, and none of them overdue.

**Completion.** Derived the first time somebody has been exposed to every item
in a course. It is recorded, because unlike retention it is a fact about the
past that does not decay.

The same reasoning applies in both directions. Facts about the past get stored.
Judgements about now get computed.

## Tenancy

Every tenant-owned model carries a `default_scope` that **raises** when no
organisation is in scope, rather than quietly returning everything:

```ruby
raise MissingOrganisationError if Current.organisation_id.nil?
```

A forgotten scope becomes a 401 instead of a cross-tenant data leak. Two things
I had to work around:

- Rails evaluates `default_scope` inside `new` as well as on reads, because it
  seeds attributes — so factories wrap both `initialize_with` and `to_create`.
- Rails' built-in `uniqueness` validator queries *through* the default scope,
  which is the wrong fence: uniqueness belongs to the record's own organisation,
  not the request's. `unique_within_organisation` replaces it.

There is one deliberate escape hatch, `unscoped_across_organisations`, for work
that genuinely spans tenants — seeds, provisioning, reporting. It opens the read
fence **and** the write validation. A hatch that let reads through but not
writes would push that work into raw SQL, where nothing is checked at all.

## The API

Eight routes, plus a health check. Token authentication, JWT HS256, 12-hour
expiry, carrying only `sub`, `iat` and `exp` — no roles or names, so a stale
token cannot assert stale permissions. Tokens issued before a password change
are refused, as are tokens for deactivated accounts.

| Method | Path | Purpose |
|---|---|---|
| `POST` | `/api/v1/session` | Sign in |
| `DELETE` | `/api/v1/session` | Sign out |
| `GET` | `/api/v1/me` | The current user |
| `GET` | `/api/v1/queue` | Today's cards |
| `POST` | `/api/v1/queue/answers` | Record an answer |
| `GET` | `/api/v1/courses` | Courses with their three numbers |
| `GET` | `/api/v1/courses/:slug` | One course and its material |
| `POST` | `/api/v1/courses/:slug/enrol` | Enrol |

Sign-in returns the same response for an unknown address and a wrong password,
so the endpoint cannot be used to find out who has an account.

Authorisation is Pundit. `ReviewSchedulePolicy::Scope` is `where(user_id:
user.id)` — nobody reads another person's queue, including administrators.

## Running it

Postgres, Ruby 4.0, Node. The API is on port 3998 and the front end on 5174,
both chosen to sit beside other projects without colliding.

```bash
cd api && bundle install && bin/rails db:setup && bin/rails server -p 3998
```

```bash
cd web && npm install && npm run dev
```

Then sign in at `http://localhost:5174` as `admin@lagos-advisory.test` or
`learner5@lagos-advisory.test`, password `demo-password`.

The review session is reachable entirely from the keyboard: space reveals, then
1, 2 or 3 grades. A daily habit that requires reaching for the mouse on every
card is a daily habit that stops.

## The demo data

Seeded against a fictional Lagos firm: two courses — NDPR for client-facing
teams, and coaching conversations — fourteen questions, ten people. It produces:

```
NDPR for client-facing teams: enrolled 8, completed 6, retained 4
```

Two of the six who finished have stopped answering and have fallen out of
*retained*. That is the whole argument, visible on first run.

Every history in the seeds is generated by **actually answering questions
through `RecordAnswer`**, not by writing plausible-looking rows. Data that never
went through the code under test is data that can disagree with it.

The seeds are re-runnable. That sounds obvious and was not: review attempts are
append-only, and the first implementation used `readonly?`, which Rails also
checks on `destroy`. The records were undeletable, so the seeds worked exactly
once against an empty database. Attempts now refuse *amendment* and permit
deletion — erasing an organisation has to remove its history with it, and under
the NDPR this course teaches, a row that cannot be deleted is a defect rather
than a safeguard.

## What the tests cover

75 examples. The ones that earn their place:

- **The scheduler**, against the published algorithm's own worked numbers,
  including the ease-ordering detail above.
- **Retention**, including the self-healing case — somebody who lapses and
  catches up is retained again without intervention.
- **Tenant isolation**, on every endpoint, and both halves of the fence: reads
  refused without an organisation, writes refused into another one, the escape
  hatch opening both, and closing again when the block raises.
- **Immutability**, in both directions: an attempt cannot be amended, and can
  still be destroyed.
- **The small-sample floor**, which has to suppress rates rather than round
  them.

Where a gate matters, I break the implementation and confirm the suite goes red.
Removing the overdue check from retention fails six examples; removing the
update guard from attempts fails one; reinstating `readonly?` fails a different
one. A test that passes whether or not the code works is worse than no test,
because it is believed.

## What I measured

The plan promised the queue would be measured rather than assumed, so it was —
and the result contradicted me.

At a realistic hundred schedules per learner, Postgres **ignores** the composite
due-queue index entirely and uses the plain `user_id` index, at 0.06 ms.
Fetching a hundred rows and sorting them is cheaper than a composite descent.
The index I had carefully designed was doing nothing.

It starts paying at a volume one learner can barely reach:

| One learner, 40,000 schedules | Plan | Time |
|---|---|---|
| With the composite index | Index scan | **0.76 ms** |
| Without it | Sequential scan | **7.64 ms** |

Kept, because it costs little on write and is the difference between fine and
ten times worse at the top end. The ceiling is low by construction, which I
found by writing a load script that violated it: the unique index on `(user_id,
retrieval_item_id)` means a learner cannot hold more schedules than there are
distinct questions they have met.

The measurement is recorded in the migration, so the next person does not have
to redo it.

## What is not here

Deliberately out of scope: video hosting, payments, mobile apps, SCORM and xAPI,
discussion forums, live classes. This is a retention engine, not a learning
management system, and a feature list long enough to compete with Moodle would
be a feature list nobody finished.

## Status

Built and tested: the domain and its invariant, the scheduler, authentication
and authorisation, the API, the daily queue, and the front end.

**Not deployed.** Azure hosting was in the original plan and has been dropped.
The repository is the deliverable, and the quick start above runs the whole
thing — API, front end and demo data — on a laptop in two commands.

Built with Rails 8.1, Ruby 4.0, PostgreSQL, React 19, Vite 8, TypeScript and
Tailwind 4. Ten tables, twelve models, six services, three policies, 75 tests.

## Copyright and licence

Copyright © 2026 Marvellous Bamisaye. No licence is granted: this repository is
public so the work can be read, not so it can be reused. Ask if you want to.

The course content is original. The NDPR questions were written for this project
from the regulation's own provisions, which are law and therefore factual — no
commentary or training material from any other source is reproduced here.

**SM-2** is Piotr Woźniak's, published in 1987 and described openly by him
since. The algorithm is widely reimplemented — Anki's scheduler descends from it
— and what is implemented here is that published description, not SuperMemo's
code.
