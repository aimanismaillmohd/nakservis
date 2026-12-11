import Link from "next/link";
import type { Metadata } from "next";
import { api } from "@/lib/api";
import type { Booking, Paginated } from "@/lib/types";
import { Badge, Card, PageHeader, formatDate, formatDay, formatRM, input, btn, statusLabels } from "@/components/ui";

// Live, per-admin data: always fetched fresh (loading.tsx shows while it loads).
export const instant = false;

export const metadata: Metadata = { title: "Bookings" };

const filters = [
  { value: "", label: "All" },
  { value: "matching", label: "Finding supplier" },
  { value: "accepted", label: "Confirmed" },
  { value: "in_progress", label: "In progress" },
  { value: "completed", label: "Completed" },
  { value: "no_supplier", label: "No supplier" },
  { value: "cancelled", label: "Cancelled" },
];

export default async function BookingsPage({ searchParams }: PageProps<"/bookings">) {
  const sp = await searchParams;
  const status = typeof sp.status === "string" ? sp.status : "";
  const q = typeof sp.q === "string" ? sp.q.trim() : "";
  const page = Number(sp.page) > 1 ? Number(sp.page) : 1;
  const query = new URLSearchParams({ page: String(page) });
  if (status) query.set("status", status);
  if (q) query.set("q", q);
  const result = await api<Paginated<Booking>>(`/admin/bookings?${query}`);
  const base = `/bookings?${new URLSearchParams({ status, q })}`;

  return (
    <>
      <PageHeader title="Bookings" subtitle="Each booking is offered to one matching supplier at a time; an invitation lasts 2 hours." />
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div className="flex flex-wrap gap-2" role="tablist" aria-label="Filter by status">
          {filters.map((f) => (
            <Link
              key={f.label}
              href={`/bookings?${new URLSearchParams({ status: f.value, q })}`}
              aria-current={status === f.value ? "page" : undefined}
              className={`inline-flex h-10 items-center rounded-full border px-4 text-sm font-semibold ${status === f.value ? "border-[#0B7A65] bg-[#0B7A65] text-white" : "border-[#CBD3DA] bg-white text-[#0F2A3D] hover:bg-[#F5F7F8]"}`}
            >
              {f.label}
            </Link>
          ))}
        </div>
        <form action="/bookings" className="flex gap-2">
          <input type="hidden" name="status" value={status} />
          <input name="q" defaultValue={q} aria-label="Search by reference" placeholder="NKS-…" className={`${input} w-40`} />
          <button className={btn.secondary}>Search</button>
        </form>
      </div>

      <Card className="overflow-x-auto">
        {result.data.length === 0 ? (
          <p className="p-8 text-center text-sm text-[#5B6B78]">No bookings in this list.</p>
        ) : (
          <table className="w-full border-collapse text-left text-sm">
            <thead>
              <tr className="border-b border-[#E3E7EB] text-xs text-[#5B6B78]">
                <th className="px-4 py-3 font-bold">Reference</th>
                <th className="px-4 py-3 font-bold">Service</th>
                <th className="px-4 py-3 font-bold">Area</th>
                <th className="px-4 py-3 font-bold">Date</th>
                <th className="px-4 py-3 font-bold">Customer</th>
                <th className="px-4 py-3 font-bold">Supplier</th>
                <th className="px-4 py-3 font-bold">Amount</th>
                <th className="px-4 py-3 font-bold">Booked</th>
                <th className="px-4 py-3 font-bold">Status</th>
              </tr>
            </thead>
            <tbody>
              {result.data.map((b) => (
                <tr key={b.id} className="border-b border-[#EEF1F3] last:border-0 hover:bg-[#F5F7F8]">
                  <td className="whitespace-nowrap px-4 py-3">
                    <Link href={`/bookings/${b.id}`} className="font-bold text-[#0B7A65] hover:underline">{b.reference}</Link>
                  </td>
                  <td className="px-4 py-3">{b.service?.name ?? "—"}</td>
                  <td className="px-4 py-3">{b.area?.name ?? "—"}</td>
                  <td className="whitespace-nowrap px-4 py-3">{formatDay(b.preferred_date)}{b.visit_time ? `, ${b.visit_time}` : ""}</td>
                  <td className="px-4 py-3">{b.customer?.name ?? "—"}</td>
                  <td className="px-4 py-3">{b.supplier?.business_name ?? "—"}</td>
                  <td className="whitespace-nowrap px-4 py-3">{formatRM(b.final_amount_sen ?? b.quotations?.find((q) => q.status === "approved")?.total_sen)}</td>
                  <td className="whitespace-nowrap px-4 py-3">{formatDate(b.created_at)}</td>
                  <td className="px-4 py-3"><Badge value={b.status} label={statusLabels[b.status]} /></td>
                </tr>
              ))}
            </tbody>
          </table>
        )}
      </Card>
      {result.meta.last_page > 1 && (
        <div className="flex items-center gap-3 text-sm">
          {page > 1 && <Link className="font-semibold text-[#0B7A65]" href={`${base}&page=${page - 1}`}>← Previous</Link>}
          <span className="text-[#5B6B78]">Page {page} of {result.meta.last_page}</span>
          {page < result.meta.last_page && <Link className="font-semibold text-[#0B7A65]" href={`${base}&page=${page + 1}`}>Next →</Link>}
        </div>
      )}
    </>
  );
}
