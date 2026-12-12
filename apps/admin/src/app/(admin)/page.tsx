import Link from "next/link";
import { api } from "@/lib/api";
import type { Area, Booking, Category, Paginated, Payment, Payout, SupplierProfile, User } from "@/lib/types";
import { Card, PageHeader } from "@/components/ui";

// Live, per-admin data: always fetched fresh (loading.tsx shows while it loads).
export const instant = false;

export default async function OverviewPage() {
  const [pending, suppliers, customers, categories, matching, noSupplier, areas, inProgress, completed, payoutsDue, refundsDue] = await Promise.all([
    api<Paginated<SupplierProfile>>("/admin/suppliers?status=pending"),
    api<Paginated<User>>("/admin/users?role=supplier"),
    api<Paginated<User>>("/admin/users?role=customer"),
    api<{ data: Category[] }>("/admin/categories"),
    api<Paginated<Booking>>("/admin/bookings?status=matching"),
    api<Paginated<Booking>>("/admin/bookings?status=no_supplier"),
    api<{ data: Area[] }>("/admin/areas"),
    api<Paginated<Booking>>("/admin/bookings?status=in_progress"),
    api<Paginated<Booking>>("/admin/bookings?status=completed"),
    api<Paginated<Payout>>("/admin/payouts?status=due"),
    api<Paginated<Payment>>("/admin/payments?status=refund_due"),
  ]);
  const openDistricts = areas.data.filter((a) => a.is_open && a.is_active !== false).length;
  const activeCategories = categories.data.filter((c) => c.is_active).length;
  const services = categories.data.reduce((n, c) => n + (c.services_count ?? 0), 0);

  const stats = [
    { label: "Bookings finding a supplier", value: matching.meta.total, href: "/bookings?status=matching" },
    { label: "Bookings with no supplier", value: noSupplier.meta.total, href: "/bookings?status=no_supplier" },
    { label: "Jobs in progress", value: inProgress.meta.total, href: "/bookings?status=in_progress" },
    { label: "Jobs completed", value: completed.meta.total, href: "/bookings?status=completed" },
    { label: "Supplier payouts due", value: payoutsDue.meta.total, href: "/money" },
    { label: "Refunds to make", value: refundsDue.meta.total, href: "/money" },
    { label: "Suppliers awaiting verification", value: pending.meta.total, href: "/suppliers?status=pending" },
    { label: "Suppliers", value: suppliers.meta.total, href: "/users?role=supplier" },
    { label: "Customers", value: customers.meta.total, href: "/users?role=customer" },
    { label: "Active categories", value: `${activeCategories} / ${categories.data.length}`, href: "/catalogue" },
    { label: "Services in catalogue", value: services, href: "/catalogue" },
    { label: "Open districts", value: `${openDistricts} / ${areas.data.length}`, href: "/areas" },
  ];

  return (
    <>
      <PageHeader title="Overview" subtitle="Live figures from the NAKservis database." />
      <div className="grid grid-cols-[repeat(auto-fit,minmax(200px,1fr))] gap-4">
        {stats.map((s) => (
          <Link key={s.label} href={s.href} className="rounded-2xl border border-[#E3E7EB] bg-white p-5 hover:border-[#0B7A65]">
            <div className="text-sm text-[#5B6B78]">{s.label}</div>
            <div className="mt-2 text-3xl font-extrabold">{s.value}</div>
          </Link>
        ))}
      </div>
      {pending.meta.total > 0 && (
        <Card className="flex flex-wrap items-center justify-between gap-3 p-5">
          <div>
            <div className="font-bold">{pending.meta.total} supplier application{pending.meta.total === 1 ? "" : "s"} waiting</div>
            <div className="text-sm text-[#5B6B78]">Suppliers cannot receive bookings until you approve them.</div>
          </div>
          <Link href="/suppliers?status=pending" className="inline-flex h-11 items-center rounded-xl bg-[#0B7A65] px-4 text-sm font-bold text-white hover:bg-[#075C4C]">
            Review applications
          </Link>
        </Card>
      )}
    </>
  );
}
