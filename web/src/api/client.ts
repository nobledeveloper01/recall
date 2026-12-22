import type {
  AnswerResult, CourseDetail, CourseSummary, Queue, User,
} from "./types";

const TOKEN_KEY = "recall.token";

export const token = {
  get: () => localStorage.getItem(TOKEN_KEY),
  set: (value: string) => localStorage.setItem(TOKEN_KEY, value),
  clear: () => localStorage.removeItem(TOKEN_KEY),
};

export class ApiError extends Error {
  // Declared and assigned rather than a constructor parameter property: this
  // project builds with erasableSyntaxOnly, which rules out syntax that needs
  // TypeScript to emit code rather than just strip types.
  status: number;

  constructor(status: number, message: string) {
    super(message);
    this.status = status;
  }
}

async function request<T>(path: string, init: RequestInit = {}): Promise<T> {
  const bearer = token.get();
  const response = await fetch(`/api/v1${path}`, {
    ...init,
    headers: {
      "Content-Type": "application/json",
      ...(bearer ? { Authorization: `Bearer ${bearer}` } : {}),
      ...init.headers,
    },
  });

  if (response.status === 204) return undefined as T;

  const body = await response.json().catch(() => ({}));

  if (!response.ok) {
    // The server's own message where it wrote one: it knows why it refused,
    // and "Request failed" tells the reader nothing they can act on.
    throw new ApiError(
      response.status,
      body.message ?? body.error ?? `Request failed (${response.status})`,
    );
  }

  return body as T;
}

export const api = {
  signIn: (email: string, password: string) =>
    request<{ token: string; user: User }>("/session", {
      method: "POST",
      body: JSON.stringify({ email, password }),
    }),

  me: () => request<{ user: User }>("/me"),

  queue: () => request<Queue>("/queue"),

  answer: (retrieval_item_id: number, grade: number) =>
    request<AnswerResult>("/queue/answers", {
      method: "POST",
      body: JSON.stringify({ retrieval_item_id, grade }),
    }),

  courses: () => request<{ courses: CourseSummary[] }>("/courses"),

  course: (slug: string) => request<{ course: CourseDetail }>(`/courses/${slug}`),

  enrol: (slug: string) =>
    request<{ enrolment: { id: number } }>(`/courses/${slug}/enrol`, { method: "POST" }),
};
