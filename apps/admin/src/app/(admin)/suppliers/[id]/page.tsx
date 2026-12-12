import Link from "next/link";
import { notFound } from "next/navigation";
import { api, ApiError } from "@/lib/api";
import { approveSupplier, rejectSupplier } from "@/app/actions";
import type { SupplierProfile } from "@/lib/types";
import { ActionButton, RejectForm } from "@/components/forms";
import { Badge, Card, Notice, PageHeader, formatDate } from "@/components/ui";

// Live, per-admin data: always fetched fresh (loading.tsx shows while it loads).
export const instant = false;

const days = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"];

export default async function SupplierPage({ params }: PageProps<"/suppliers/[id]">) {
  const { id } = await params;
  let s: SupplierProfile;
  try {
    s = (await api<{ data: SupplierProfile }>(`/admin/suppliers/${encodeURIComponent(id)}`)).data;
  } catch (e) {
    if (e instanceof ApiError && e.status === 404) notFound();
    throw e;
  }

  const rows: [string, string | null | undefined][] = [
    ["Business name", s.business_name],
    ["Business type", s.business_type === "company" ? "Company (Sdn Bhd / enterprise)" : s.business_type === "individual" ? "Individual" : null],
    ["SSM number", s.ssm_number],
    ["Contact person", s.contact_name],
    ["Team size (manpower)", s.team_size ? `${s.team_size} worker${s.team_size === 1 ? "" : "s"}` : "Not given yet"],
    ["Phone", s.phone],
    ["Coverage notes", s.service_area],
    ["About", s.bio],
    ["Submitted", formatDate(s.submitted_at)],
    ["Verified", formatDate(s.verified_at)],
    ["Payout share", s.payout_percent === undefined ? null : `${s.payout_percent}% to the supplier, ${100 - s.payout_percent}% NAKservis commission`],
    ["Bank account", s.bank_account ? `${s.bank_account.bank_name} ····${s.bank_account.account_number_last4} (${s.bank_account.account_holder})` : "Not added"],
    ["Customer rating", s.rating?.count ? `${s.rating.average?.toFixed(1)} / 5 from ${s.rating.count} review${s.rating.count === 1 ? "" : "s"}` : "No reviews yet"],
  ];

  return (
    <>
      <Link href="/suppliers" className="text-sm font-semibold text-[#0B7A65]">← All suppliers</Link>
      <PageHeader title={s.business_name ?? "Unnamed supplier"} subtitle="Supplier application">
        <Badge value={s.verification_status} />
      </PageHeader>

      {s.verification_status === "rejected" && s.rejection_reason && (
        <Notice tone="error">Rejected: {s.rejection_reason}</Notice>
      )}

      <div className="flex flex-wrap gap-6">
        <Card className="flex-[2_1_420px] p-6">
          <h2 className="mb-4 font-bold">Details</h2>
          <dl className="grid grid-cols-[minmax(120px,180px)_1fr] gap-x-4 gap-y-3 text-sm">
            {rows.map(([label, value]) => (
              <div key={label} className="contents">
                <dt className="text-[#5B6B78]">{label}</dt>
                <dd className="font-medium">{value || "—"}</dd>
              </div>
            ))}
          </dl>

          <h2 className="mb-3 mt-8 font-bold">Services offered</h2>
          <div className="flex flex-wrap gap-2">
            {s.services?.length ? s.services.map((sv) => (
              <span key={sv.id} className="rounded-full bg-[#E6F3F0] px-3 py-1.5 text-sm font-semibold text-[#075C4C]">{sv.name}</span>
            )) : <span className="text-sm text-[#5B6B78]">None selected</span>}
          </div>

          <h2 className="mb-3 mt-8 font-bold">Areas covered</h2>
          <div className="flex flex-wrap gap-2">
            {s.areas?.length ? s.areas.map((a) => (
              <span key={a.id} className={`rounded-full px-3 py-1.5 text-sm font-semibold ${a.is_open ? "bg-[#EAF0F6] text-[#1F3A52]" : "bg-[#FDF1D8] text-[#7A4F00]"}`}>
                {a.name === a.state ? a.name : `${a.name}, ${a.state}`}{a.is_open ? "" : " · coming soon"}
              </span>
            )) : <span className="text-sm text-[#5B6B78]">None selected. This supplier will not receive bookings.</span>}
          </div>

          <h2 className="mb-3 mt-8 font-bold">Weekly availability</h2>
          {s.availability?.length ? (
            <ul className="flex flex-col gap-1 text-sm">
              {s.availability.map((a, i) => <li key={i}>{days[a.day_of_week]} · {a.start_time} – {a.end_time}</li>)}
            </ul>
          ) : <p className="text-sm text-[#5B6B78]">Not set</p>}
        </Card>

        <Card className="flex flex-[1_1_300px] flex-col gap-4 self-start p-6">
          <h2 className="font-bold">Decision</h2>
          {s.verification_status === "pending" ? (
            <>
              <p className="text-sm text-[#5B6B78]">Check the business name and SSM number against SSM records before approving. Verification documents will be added in a later sprint. Bookings are only offered in the areas listed.</p>
              <ActionButton action={approveSupplier.bind(null, s.id)} label="Approve supplier" pendingLabel="Approving…" confirm={`Approve ${s.business_name}? They will be able to receive bookings.`} />
              <div className="h-px bg-[#E3E7EB]" />
              <RejectForm action={rejectSupplier.bind(null, s.id)} />
            </>
          ) : (
            <p className="text-sm text-[#5B6B78]">
              {s.verification_status === "draft"
                ? "This supplier has not submitted their profile for verification yet."
                : `This application is ${s.verification_status}. Only waiting applications can be decided.`}
            </p>
          )}
        </Card>
      </div>
    </>
  );
}
