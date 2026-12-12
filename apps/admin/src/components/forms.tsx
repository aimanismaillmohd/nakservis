"use client";

import { useActionState, useRef, useEffect } from "react";
import type { ActionState } from "@/lib/types";
import { btn, input, Notice } from "./ui";
import type { Category } from "@/lib/types";

type Action = (state: ActionState, form: FormData) => Promise<ActionState>;
const initial: ActionState = {};

function Feedback({ state }: { state: ActionState }) {
  if (state.error) return <Notice tone="error">{state.error}</Notice>;
  if (state.message) return <Notice tone="success">{state.message}</Notice>;
  return null;
}

/** Clears a form after a successful submit. */
function useResetOnSuccess(state: ActionState) {
  const ref = useRef<HTMLFormElement>(null);
  useEffect(() => {
    if (state.ok) ref.current?.reset();
  }, [state]);
  return ref;
}

export function LoginForm({ action, notice }: { action: Action; notice?: string }) {
  const [state, formAction, pending] = useActionState(action, initial);
  return (
    <form action={formAction} className="flex flex-col gap-4">
      {notice && !state.error && <Notice>{notice}</Notice>}
      {state.error && <Notice tone="error">{state.error}</Notice>}
      <label className="flex flex-col gap-1.5 text-sm font-semibold text-[#0F2A3D]">
        Email
        <input name="email" type="email" required autoComplete="username" className={input} />
      </label>
      <label className="flex flex-col gap-1.5 text-sm font-semibold text-[#0F2A3D]">
        Password
        <input name="password" type="password" required autoComplete="current-password" className={input} />
      </label>
      <button disabled={pending} className={`${btn.primary} mt-2 h-12 text-base`}>
        {pending ? "Signing in…" : "Sign in"}
      </button>
    </form>
  );
}

/** A single button that runs an action, with optional confirmation. */
export function ActionButton({
  action, label, pendingLabel, variant = "primary", confirm,
}: { action: Action; label: string; pendingLabel?: string; variant?: keyof typeof btn; confirm?: string }) {
  const [state, formAction, pending] = useActionState(action, initial);
  return (
    <form
      action={formAction}
      onSubmit={(e) => { if (confirm && !window.confirm(confirm)) e.preventDefault(); }}
      className="flex flex-col gap-2"
    >
      <button disabled={pending} className={btn[variant]}>{pending ? pendingLabel ?? "Saving…" : label}</button>
      {state.error && <Notice tone="error">{state.error}</Notice>}
    </form>
  );
}

export function RejectForm({ action }: { action: Action }) {
  const [state, formAction, pending] = useActionState(action, initial);
  return (
    <form action={formAction} className="flex flex-col gap-3">
      <label className="flex flex-col gap-1.5 text-sm font-semibold text-[#0F2A3D]">
        Reason for rejection (the supplier will see this)
        <textarea name="reason" required maxLength={1000} rows={3} className={`${input} h-auto py-2`} placeholder="e.g. SSM certificate is unreadable. Please upload a clearer copy." />
      </label>
      <button disabled={pending} className={btn.danger}>{pending ? "Rejecting…" : "Reject application"}</button>
      <Feedback state={state} />
    </form>
  );
}

export function AddCategoryForm({ action }: { action: Action }) {
  const [state, formAction, pending] = useActionState(action, initial);
  const ref = useResetOnSuccess(state);
  return (
    <form ref={ref} action={formAction} className="flex flex-col gap-3">
      <div className="flex flex-wrap gap-3">
        <label className="flex min-w-48 flex-1 flex-col gap-1.5 text-sm font-semibold text-[#0F2A3D]">
          Category name
          <input name="name" required maxLength={100} className={input} placeholder="e.g. Gardening" />
        </label>
        <label className="flex min-w-64 flex-[2] flex-col gap-1.5 text-sm font-semibold text-[#0F2A3D]">
          Description (optional)
          <input name="description" maxLength={500} className={input} />
        </label>
      </div>
      <div><button disabled={pending} className={btn.primary}>{pending ? "Adding…" : "Add category"}</button></div>
      <Feedback state={state} />
    </form>
  );
}

export function AddServiceForm({ action, categories }: { action: Action; categories: Category[] }) {
  const [state, formAction, pending] = useActionState(action, initial);
  const ref = useResetOnSuccess(state);
  return (
    <form ref={ref} action={formAction} className="flex flex-col gap-3">
      <div className="flex flex-wrap gap-3">
        <label className="flex min-w-48 flex-1 flex-col gap-1.5 text-sm font-semibold text-[#0F2A3D]">
          Category
          <select name="category_id" required className={input} defaultValue="">
            <option value="" disabled>Choose…</option>
            {categories.map((c) => <option key={c.id} value={c.id}>{c.name}</option>)}
          </select>
        </label>
        <label className="flex min-w-64 flex-[2] flex-col gap-1.5 text-sm font-semibold text-[#0F2A3D]">
          Service name
          <input name="name" required maxLength={100} className={input} placeholder="e.g. Grass cutting" />
        </label>
      </div>
      <div><button disabled={pending} className={btn.primary}>{pending ? "Adding…" : "Add service"}</button></div>
      <Feedback state={state} />
    </form>
  );
}

export function SuspendForm({ action }: { action: Action }) {
  const [state, formAction, pending] = useActionState(action, initial);
  return (
    <form action={formAction} className="flex flex-wrap items-start gap-2">
      <input name="reason" aria-label="Reason for suspension" required maxLength={500} placeholder="Reason" className={`${input} h-9 w-40`} />
      <button disabled={pending} className={`${btn.danger} h-9 px-3`}>{pending ? "…" : "Suspend"}</button>
      {state.error && <span className="w-full text-xs text-[#912018]">{state.error}</span>}
    </form>
  );
}

export function CancelBookingForm({ action }: { action: Action }) {
  const [state, formAction, pending] = useActionState(action, initial);
  return (
    <form action={formAction} className="flex flex-col gap-3">
      <label className="flex flex-col gap-1.5 text-sm font-semibold text-[#0F2A3D]">
        Reason for cancelling (the customer will see this)
        <textarea name="reason" required maxLength={500} rows={3} className={`${input} h-auto py-2`} placeholder="e.g. Duplicate of booking NKS-…" />
      </label>
      <button disabled={pending} className={btn.danger}>{pending ? "Cancelling…" : "Cancel booking"}</button>
      <Feedback state={state} />
    </form>
  );
}

export function AddAreaForm({ action, states }: { action: Action; states: string[] }) {
  const [state, formAction, pending] = useActionState(action, initial);
  const ref = useResetOnSuccess(state);
  return (
    <form ref={ref} action={formAction} className="flex flex-col gap-3">
      <div className="flex flex-wrap gap-3">
        <label className="flex min-w-48 flex-1 flex-col gap-1.5 text-sm font-semibold text-[#0F2A3D]">
          State
          <input name="state" required maxLength={60} list="area-states" className={input} placeholder="e.g. Selangor" />
          <datalist id="area-states">{states.map((s) => <option key={s} value={s} />)}</datalist>
        </label>
        <label className="flex min-w-48 flex-1 flex-col gap-1.5 text-sm font-semibold text-[#0F2A3D]">
          District
          <input name="name" required maxLength={100} className={input} placeholder="e.g. Kuala Langat" />
        </label>
      </div>
      <div><button disabled={pending} className={btn.primary}>{pending ? "Adding…" : "Add district"}</button></div>
      <Feedback state={state} />
    </form>
  );
}

/** One-line form: the bank or provider reference, then confirm. */
export function ReferenceForm({ action, label, placeholder }: { action: Action; label: string; placeholder: string }) {
  const [state, formAction, pending] = useActionState(action, initial);
  return (
    <form action={formAction} className="flex flex-wrap items-start gap-2">
      <input name="reference" aria-label={`Reference for ${label.toLowerCase()}`} required maxLength={120} placeholder={placeholder} className={`${input} h-9 w-44`} />
      <button disabled={pending} className={`${btn.primary} h-9 px-3`}>{pending ? "…" : label}</button>
      {state.error && <span className="w-full text-xs text-[#912018]">{state.error}</span>}
    </form>
  );
}
