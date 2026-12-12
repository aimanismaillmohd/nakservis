import Link from "next/link";
import type { Metadata } from "next";
import { api } from "@/lib/api";
import type { Paginated, SupplierProfile } from "@/lib/types";
import { Badge, Card, PageHeader, formatDate } from "@/components/ui";

// Live, per-admin data: always fetched fresh (loading.tsx shows while it loads).
export const instant = false;

export const metadata: Metadata = { title: "Supplier verification" };

const filters = [
  { value: "pending", label: "Waiting" },
  { value: "approved", label: "Approved" },
  { value: "rejected", label: "Rejected" },
  { value: "draft", label: "Not submitted" },
  { value: "", label: "All" },
];

export default async function SuppliersPage({ searchParams }: PageProps<"/suppliers">) {
  const sp = await searchParams;
  const status = typeof sp.status === "string" ? sp.status : "pending";
  const page = Number(sp.page) > 1 ? Number(sp.page) : 1;
  const query = new URLSearchParams({ page: String(page) });
  if (status) query.set("status", status);
  const result = await api<Paginated<SupplierProfile>>(`/admin/suppliers?${query}`);

  return (
    <>
      <PageHeader title="Supplier verification" subtitle="Check each supplier's details before they can receive bookings." />
      <div className="flex flex-wrap gap-2" role="tablist" aria-label="Filter by status">
        {filters.map((f) => (
          <Link
            key={f.label}
            href={f.value ? `/suppliers?status=${f.value}` : "/suppliers?status="}
            aria-current={status === f.value ? "page" : undefined}
            className={`inline-flex h-10 items-center rounded-full border px-4 text-sm font-semibold ${status === f.value ? "border-[#0B7A65] bg-[#0B7A65] text-white" : "border-[#CBD3DA] bg-white text-[#0F2A3D] hover:bg-[#F5F7F8]"}`}
          >
            {f.label}
          </Link>
        ))}
      </div>

      <Card className="overflow-x-auto">
        {result.data.length === 0 ? (
          <p className="p-8 text-center text-sm text-[#5B6B78]">No suppliers in this list.</p>
        ) : (
          <table className="w-full border-collapse text-left text-sm">
            <thead>
              <tr className="border-b border-[#E3E7EB] text-xs text-[#5B6B78]">
                <th className="px-4 py-3 font-bold">Business</th>
                <th className="px-4 py-3 font-bold">Phone</th>
                <th className="px-4 py-3 font-bold">Area</th>
                <th className="px-4 py-3 font-bold">Services</th>
                <th className="px-4 py-3 font-bold">Team</th>
                <th className="px-4 py-3 font-bold">Submitted</th>
                <th className="px-4 py-3 font-bold">Status</th>
              </tr>
            </thead>
            <tbody>
              {result.data.map((s) => (
                <tr key={s.id} className="border-b border-[#EEF1F3] last:border-0 hover:bg-[#F5F7F8]">
                  <td className="px-4 py-3">
                    <Link href={`/suppliers/${s.id}`} className="font-bold text-[#0B7A65] hover:underline">
                      {s.business_name ?? "(no business name yet)"}
                    </Link>
                    <div className="text-xs text-[#5B6B78]">{s.contact_name ?? "—"}</div>
                  </td>
                  <td className="whitespace-nowrap px-4 py-3">{s.phone ?? "—"}</td>
                  <td className="px-4 py-3">{s.service_area ?? "—"}</td>
                  <td className="px-4 py-3">{s.services?.length ?? 0}</td>
                  <td className="whitespace-nowrap px-4 py-3">{s.team_size ? `${s.team_size} worker${s.team_size === 1 ? "" : "s"}` : "—"}</td>
                  <td className="whitespace-nowrap px-4 py-3">{formatDate(s.submitted_at)}</td>
                  <td className="px-4 py-3"><Badge value={s.verification_status} /></td>
                </tr>
              ))}
            </tbody>
          </table>
        )}
      </Card>
      <Pager page={result.meta.current_page} last={result.meta.last_page} base={`/suppliers?status=${status}`} />
    </>
  );
}

function Pager({ page, last, base }: { page: number; last: number; base: string }) {
  if (last <= 1) return null;
  return (
    <div className="flex items-center gap-3 text-sm">
      {page > 1 && <Link className="font-semibold text-[#0B7A65]" href={`${base}&page=${page - 1}`}>← Previous</Link>}
      <span className="text-[#5B6B78]">Page {page} of {last}</span>
      {page < last && <Link className="font-semibold text-[#0B7A65]" href={`${base}&page=${page + 1}`}>Next →</Link>}
    </div>
  );
}
