import "server-only";
import { cookies } from "next/headers";
import { redirect } from "next/navigation";

const API_URL = process.env.NAKSERVIS_API_URL ?? "http://127.0.0.1:8000/api/v1";
export const SESSION_COOKIE = "nks_admin_token";

export class ApiError extends Error {
  constructor(
    public status: number,
    public body: { message?: string; errors?: Record<string, string[]> } | null,
  ) {
    super(body?.message ?? `API request failed (${status})`);
  }

  /** First validation message if there is one, else the general message. */
  get friendly(): string {
    const first = this.body?.errors ? Object.values(this.body.errors)[0]?.[0] : undefined;
    return first ?? this.message;
  }
}

type Options = { method?: "GET" | "POST" | "PUT" | "PATCH"; body?: unknown; auth?: boolean };

/**
 * Calls the Laravel API from the server. The admin token lives in an httpOnly
 * cookie and never reaches browser JavaScript.
 */
export async function api<T>(path: string, { method = "GET", body, auth = true }: Options = {}): Promise<T> {
  const headers: Record<string, string> = { Accept: "application/json" };
  if (body !== undefined) headers["Content-Type"] = "application/json";

  if (auth) {
    const token = (await cookies()).get(SESSION_COOKIE)?.value;
    if (!token) redirect("/login");
    headers.Authorization = `Bearer ${token}`;
  }

  let res: Response;
  try {
    res = await fetch(`${API_URL}${path}`, {
      method,
      headers,
      body: body === undefined ? undefined : JSON.stringify(body),
      cache: "no-store",
    });
  } catch {
    throw new ApiError(503, { message: "Cannot reach the NAKservis API. Is it running?" });
  }

  if (auth && (res.status === 401 || res.status === 403)) {
    redirect("/login?expired=1");
  }

  const data = res.status === 204 ? null : await res.json().catch(() => null);
  if (!res.ok) throw new ApiError(res.status, data);

  return data as T;
}

export async function hasSession(): Promise<boolean> {
  return Boolean((await cookies()).get(SESSION_COOKIE)?.value);
}
