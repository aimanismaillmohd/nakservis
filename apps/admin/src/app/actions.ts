"use server";

import { cookies } from "next/headers";
import { redirect } from "next/navigation";
import { refresh } from "next/cache";
import { api, ApiError, SESSION_COOKIE } from "@/lib/api";
import type { ActionState } from "@/lib/types";

// Every action below that changes data is authorised by the Laravel API itself:
// it receives the admin token from the httpOnly cookie and checks the admin role.

async function run(fn: () => Promise<unknown>, message: string): Promise<ActionState> {
  try {
    await fn();
  } catch (e) {
    if (e instanceof ApiError) return { error: e.friendly };
    throw e; // includes redirect() to /login
  }
  refresh();
  return { ok: true, message };
}

const text = (form: FormData, key: string) => String(form.get(key) ?? "").trim();

export async function login(_: ActionState, form: FormData): Promise<ActionState> {
  let token: string;
  try {
    const res = await api<{ token: string }>("/auth/admin/login", {
      method: "POST",
      auth: false,
      body: { email: text(form, "email"), password: String(form.get("password") ?? ""), device_name: "admin-dashboard" },
    });
    token = res.token;
  } catch (e) {
    if (e instanceof ApiError) {
      return { error: e.status === 429 ? "Too many attempts. Wait a minute and try again." : e.friendly };
    }
    throw e;
  }

  (await cookies()).set(SESSION_COOKIE, token, {
    httpOnly: true,
    secure: process.env.NODE_ENV === "production",
    sameSite: "lax",
    path: "/",
    maxAge: 8 * 60 * 60, // matches the API token's 8-hour expiry
  });
  redirect("/");
}

export async function logout(): Promise<void> {
  try {
    await api("/auth/logout", { method: "POST" });
  } catch {
    // Token already invalid: still clear the cookie below.
  }
  (await cookies()).delete(SESSION_COOKIE);
  redirect("/login");
}

export async function approveSupplier(id: string): Promise<ActionState> {
  return run(() => api(`/admin/suppliers/${id}/approve`, { method: "POST" }), "Supplier approved.");
}

export async function rejectSupplier(id: string, _: ActionState, form: FormData): Promise<ActionState> {
  return run(
    () => api(`/admin/suppliers/${id}/reject`, { method: "POST", body: { reason: text(form, "reason") } }),
    "Supplier rejected. They will see your reason.",
  );
}

export async function createCategory(_: ActionState, form: FormData): Promise<ActionState> {
  return run(
    () => api("/admin/categories", { method: "POST", body: { name: text(form, "name"), description: text(form, "description") || null } }),
    "Category added.",
  );
}

export async function createService(_: ActionState, form: FormData): Promise<ActionState> {
  return run(
    () => api("/admin/services", { method: "POST", body: { service_category_id: text(form, "category_id"), name: text(form, "name") } }),
    "Service added.",
  );
}

export async function setCategoryActive(id: string, active: boolean): Promise<ActionState> {
  return run(() => api(`/admin/categories/${id}`, { method: "PATCH", body: { is_active: active } }), active ? "Category shown." : "Category hidden.");
}

export async function setServiceActive(id: string, active: boolean): Promise<ActionState> {
  return run(() => api(`/admin/services/${id}`, { method: "PATCH", body: { is_active: active } }), active ? "Service shown." : "Service hidden.");
}

export async function setUserStatus(id: string, status: "active" | "suspended", _: ActionState, form: FormData): Promise<ActionState> {
  return run(
    () => api(`/admin/users/${id}/status`, { method: "PATCH", body: { status, reason: text(form, "reason") || null } }),
    status === "suspended" ? "User suspended and signed out everywhere." : "User reactivated.",
  );
}

export async function cancelBooking(id: string, _: ActionState, form: FormData): Promise<ActionState> {
  return run(
    () => api(`/admin/bookings/${id}/cancel`, { method: "POST", body: { reason: text(form, "reason") } }),
    "Booking cancelled. The customer will see your reason.",
  );
}

export async function createArea(_: ActionState, form: FormData): Promise<ActionState> {
  return run(
    () => api("/admin/areas", { method: "POST", body: { state: text(form, "state"), name: text(form, "name") } }),
    "District added. It starts as \"Coming soon\": open it when you are ready.",
  );
}

export async function setAreaOpen(id: string, open: boolean): Promise<ActionState> {
  return run(
    () => api(`/admin/areas/${id}`, { method: "PATCH", body: { is_open: open } }),
    open ? "District opened. Customers can book there now." : "District closed. Customers see \"Coming soon\".",
  );
}

export async function setAreaActive(id: string, active: boolean): Promise<ActionState> {
  return run(() => api(`/admin/areas/${id}`, { method: "PATCH", body: { is_active: active } }), active ? "Area shown." : "Area hidden.");
}

export async function markPayoutPaid(id: string, _: ActionState, form: FormData): Promise<ActionState> {
  return run(
    () => api(`/admin/payouts/${id}/paid`, { method: "POST", body: { reference: text(form, "reference") } }),
    "Payout marked as paid. The supplier sees it in their app.",
  );
}

export async function markRefunded(id: string, _: ActionState, form: FormData): Promise<ActionState> {
  return run(
    () => api(`/admin/payments/${id}/refunded`, { method: "POST", body: { reference: text(form, "reference") } }),
    "Refund recorded. The customer sees it in their app.",
  );
}
