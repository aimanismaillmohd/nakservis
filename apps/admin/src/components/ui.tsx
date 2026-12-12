import type { ReactNode } from "react";

export const btn = {
  primary: "inline-flex h-11 items-center justify-center rounded-xl bg-[#0B7A65] px-4 text-sm font-bold text-white hover:bg-[#075C4C] disabled:opacity-60",
  secondary: "inline-flex h-11 items-center justify-center rounded-xl border border-[#CBD3DA] bg-white px-4 text-sm font-bold text-[#0F2A3D] hover:bg-[#F5F7F8] disabled:opacity-60",
  danger: "inline-flex h-11 items-center justify-center rounded-xl border border-[#B42318] bg-white px-4 text-sm font-bold text-[#B42318] hover:bg-[#FEF3F2] disabled:opacity-60",
};

export const input = "h-11 w-full rounded-xl border border-[#CBD3DA] bg-white px-3 text-sm text-[#0F2A3D] outline-none focus:border-[#0B7A65] focus:ring-2 focus:ring-[#0B7A65]/20";

export function PageHeader({ title, subtitle, children }: { title: string; subtitle?: string; children?: ReactNode }) {
  return (
    <div className="flex flex-wrap items-end justify-between gap-3">
      <div>
        <h1 className="text-2xl font-extrabold text-[#0F2A3D]">{title}</h1>
        {subtitle && <p className="mt-1 text-sm text-[#5B6B78]">{subtitle}</p>}
      </div>
      {children}
    </div>
  );
}

export function Card({ children, className = "" }: { children: ReactNode; className?: string }) {
  return <div className={`rounded-2xl border border-[#E3E7EB] bg-white ${className}`}>{children}</div>;
}

const tones: Record<string, string> = {
  pending: "bg-[#FDF1D8] text-[#7A4F00]",
  draft: "bg-[#EAF0F6] text-[#1F3A52]",
  approved: "bg-[#E6F3F0] text-[#075C4C]",
  active: "bg-[#E6F3F0] text-[#075C4C]",
  rejected: "bg-[#FEF3F2] text-[#912018]",
  suspended: "bg-[#FEF3F2] text-[#912018]",
  hidden: "bg-[#EEF1F3] text-[#3D4F5C]",
  // Districts
  open: "bg-[#E6F3F0] text-[#075C4C]",
  coming_soon: "bg-[#FDF1D8] text-[#7A4F00]",
  // Bookings and invitations
  matching: "bg-[#FDF1D8] text-[#7A4F00]",
  accepted: "bg-[#E6F3F0] text-[#075C4C]",
  in_progress: "bg-[#EAF0F6] text-[#1F3A52]",
  completed: "bg-[#E6F3F0] text-[#075C4C]",
  replaced: "bg-[#EEF1F3] text-[#3D4F5C]",
  paid: "bg-[#E6F3F0] text-[#075C4C]",
  failed: "bg-[#FEF3F2] text-[#912018]",
  refund_due: "bg-[#FDF1D8] text-[#7A4F00]",
  refunded: "bg-[#EEF1F3] text-[#3D4F5C]",
  due: "bg-[#FDF1D8] text-[#7A4F00]",
  no_supplier: "bg-[#FEF3F2] text-[#912018]",
  cancelled: "bg-[#EEF1F3] text-[#3D4F5C]",
  declined: "bg-[#FEF3F2] text-[#912018]",
  expired: "bg-[#EEF1F3] text-[#3D4F5C]",
  withdrawn: "bg-[#EEF1F3] text-[#3D4F5C]",
};

/** Readable names for status values that are not plain words. */
export const statusLabels: Record<string, string> = {
  matching: "Finding supplier",
  no_supplier: "No supplier",
  in_progress: "In progress",
  refund_due: "Refund due",
  pending: "Waiting",
};

export function Badge({ value, label }: { value: string; label?: string }) {
  return (
    <span className={`inline-block rounded-lg px-2.5 py-1 text-xs font-bold capitalize ${tones[value] ?? tones.hidden}`}>
      {label ?? value}
    </span>
  );
}

export function Notice({ tone = "info", children }: { tone?: "info" | "error" | "success"; children: ReactNode }) {
  const styles = {
    info: "bg-[#EAF0F6] text-[#1F3A52]",
    error: "bg-[#FEF3F2] text-[#912018]",
    success: "bg-[#E6F3F0] text-[#075C4C]",
  };
  return <p role={tone === "error" ? "alert" : "status"} className={`rounded-xl px-4 py-3 text-sm ${styles[tone]}`}>{children}</p>;
}

/** `2026-12-12` → `Sat, 12 Dec 2026` (a calendar day, no time zone shift). */
export function formatDay(ymd: string | null | undefined): string {
  if (!ymd) return "—";
  const [y, m, d] = ymd.split("-").map(Number);
  return new Intl.DateTimeFormat("en-MY", { weekday: "short", day: "numeric", month: "short", year: "numeric", timeZone: "UTC" })
    .format(new Date(Date.UTC(y, m - 1, d)));
}

export const paymentMethods: Record<string, string> = { fpx: "FPX online banking", tng: "Touch 'n Go eWallet" };

/** Sen → `RM 1,234.50`. */
export function formatRM(sen: number | null | undefined): string {
  if (sen === null || sen === undefined) return "—";
  return `RM ${(sen / 100).toLocaleString("en-MY", { minimumFractionDigits: 2, maximumFractionDigits: 2 })}`;
}

export function formatDate(iso: string | null | undefined): string {
  if (!iso) return "—";
  return new Intl.DateTimeFormat("en-MY", { day: "numeric", month: "short", year: "numeric", hour: "numeric", minute: "2-digit" }).format(new Date(iso));
}
