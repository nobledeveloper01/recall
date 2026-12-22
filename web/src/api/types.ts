export type Role = "learner" | "coach" | "admin";

export interface User {
  id: number;
  name: string;
  email: string;
  role: Role;
  organisation: { id: number; name: string };
}

export interface Coverage {
  enrolled: number;
  completed: number;
  retained: number;
  as_of: string;
  /** Null below the small-sample floor. Never render a percentage without checking. */
  completion_rate: number | null;
  retention_rate: number | null;
  sample_too_small: boolean;
  floor: number;
}

export interface CardHistory {
  repetitions: number;
  lapses: number;
  interval_days: number;
  due_on: string;
  overdue: boolean;
}

export interface Card {
  id: number;
  prompt: string;
  /** Sent with the card: the learner reveals, compares, then grades themselves. */
  answer: string;
  kind: "free_text" | "multiple_choice";
  choices: string[];
  lesson: { id: number; title: string };
  course_id: number;
  /** Null on a fresh card: there is no history yet, and zeroes would read as a bad score. */
  history: CardHistory | null;
}

export interface Queue {
  as_of: string;
  due: Card[];
  fresh: Card[];
  counts: {
    due: number;
    overdue: number;
    fresh_remaining: number;
    fresh_cap: number;
  };
}

export interface AnswerResult {
  correct: boolean;
  answer: string;
  next_due_on: string;
  interval_days: number;
  remaining: number;
}

export interface CourseSummary {
  id: number;
  title: string;
  slug: string;
  summary: string | null;
  published: boolean;
  item_count: number;
  coverage: Coverage;
  me: {
    enrolled: boolean;
    completed: boolean;
    retained: boolean;
    holding_ratio: number | null;
  } | null;
}

export interface Lesson {
  id: number;
  title: string;
  body: string | null;
  position: number;
  item_count: number;
}

export interface Unit {
  id: number;
  title: string;
  position: number;
  lessons: Lesson[];
}

export type CourseDetail = CourseSummary & { units: Unit[] };
