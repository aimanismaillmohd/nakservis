import Link from "next/link";
import type { Metadata } from "next";
import { api } from "@/lib/api";
import { setUserStatus } from "@/app/actions";
import type { Paginated, User } from "@/lib/types";
import { ActionButton, SuspendForm } from "@/components/forms";
import { Badge, Card, PageHeader, btn, formatDate, input } from "@/components/ui";

// Live, per-admin data: always fetched fresh (loading.tsx shows while it loads).
export const instant = false;

export const metadata: Metadata = { title: "Users" };

const roles = [
  { value: "", label: "All" },
  { value: "customer", label: "Customers" },
  { value: "supplier", label: "Suppliers" },
  { value: "admin", label: "Admins" },
];

export default async function UsersPage({ searchParams }: PageProps<"/users">) {
  const sp = await searchParams;
  const role = typeof sp.role === "string" ? sp.role : "";
  const q = typeof sp.q === "string" ? sp.q : "";
  const page = Number(sp.page) > 1 ? Number(sp.page) : 1;
  const query = new URLSearchParams({ page: String(page) });
  if (role) query.set("role", role);
  if (q) query.set("q", q);
  const [result, me] = await Promise.all([
    api<Paginated<User>>(`/admin/users?${query}`),
    api<{ data: User }>("/me"),
  ]);

  return (
    <>
      <PageHeader title="Users" subtitle="Customers, suppliers and admins. Suspending someone signs them out on every device." />

      <form className="flex flex-wrap items-end gap-3" action="/users">
        <label className="flex flex-col gap-1.5 text-sm font-semibold">
          Role
          <select name="role" defaultValue={role} className={`${input} w-40`}>
            {roles.map((r) => <option key={r.value} value={r.value}>{r.label}</option>)}
          </select>
        </label>
        <label className="flex min-w-56 flex-1 flex-col gap-1.5 text-sm font-semibold">
          Search name, phone or email
          <input name="q" defaultValue={q} className={input} placeholder="e.g. 0123 or Ahmad" />
        </label>
        <button className={btn.secondary}>Search</button>
      </form>

      <Card className="overflow-x-auto">
        {result.data.length === 0 ? (
          <p className="p-8 text-center text-sm text-[#5B6B78]">No users found.</p>
        ) : (
          <table className="w-full border-collapse text-left text-sm">
            <thead>
              <tr className="border-b border-[#E3E7EB] text-xs text-[#5B6B78]">
                <th className="px-4 py-3 font-bold">Name</th>
                <th className="px-4 py-3 font-bold">Phone / email</th>
                <th className="px-4 py-3 font-bold">Role</th>
                <th className="px-4 py-3 font-bold">Joined</th>
                <th className="px-4 py-3 font-bold">Status</th>
                <th className="px-4 py-3 font-bold">Action</th>
              </tr>
            </thead>
            <tbody>
              {result.data.map((u) => (
                <tr key={u.id} className="border-b border-[#EEF1F3] align-top last:border-0">
                  <td className="px-4 py-3 font-semibold">
                    {u.name ?? u.supplier_profile?.business_name ?? <span className="font-normal text-[#5B6B78]">(profile not completed)</span>}
                    {u.role === "supplier" && u.supplier_profile && (
                      <div className="mt-1"><Link href={`/suppliers/${u.supplier_profile.id}`} className="text-xs font-semibold text-[#0B7A65]">View supplier profile →</Link></div>
                    )}
                  </td>
                  <td className="whitespace-nowrap px-4 py-3">{u.phone ?? u.email}</td>
                  <td className="px-4 py-3 capitalize">{u.role}</td>
                  <td className="whitespace-nowrap px-4 py-3">{formatDate(u.created_at)}</td>
                  <td className="px-4 py-3"><Badge value={u.status} /></td>
                  <td className="px-4 py-3">
                    {u.id === me.data.id ? (
                      <span className="text-xs text-[#5B6B78]">This is you</span>
                    ) : u.status === "active" ? (
                      <SuspendForm action={setUserStatus.bind(null, u.id, "suspended")} />
                    ) : (
                      <ActionButton action={setUserStatus.bind(null, u.id, "active")} label="Reactivate" variant="secondary" />
                    )}
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        )}
      </Card>
      {result.meta.last_page > 1 && (
        <div className="flex items-center gap-3 text-sm">
          {page > 1 && <Link className="font-semibold text-[#0B7A65]" href={`/users?${new URLSearchParams({ role, q, page: String(page - 1) })}`}>← Previous</Link>}
          <span className="text-[#5B6B78]">Page {result.meta.current_page} of {result.meta.last_page}</span>
          {page < result.meta.last_page && <Link className="font-semibold text-[#0B7A65]" href={`/users?${new URLSearchParams({ role, q, page: String(page + 1) })}`}>Next →</Link>}
        </div>
      )}
    </>
  );
}
