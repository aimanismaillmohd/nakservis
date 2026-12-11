import type { Metadata } from "next";
import { api } from "@/lib/api";
import { createArea, setAreaActive, setAreaOpen } from "@/app/actions";
import type { Area } from "@/lib/types";
import { ActionButton, AddAreaForm } from "@/components/forms";
import { Badge, Card, PageHeader } from "@/components/ui";

// Live, per-admin data: always fetched fresh (loading.tsx shows while it loads).
export const instant = false;

export const metadata: Metadata = { title: "Areas" };

export default async function AreasPage() {
  const { data: areas } = await api<{ data: Area[] }>("/admin/areas");
  const states = [...new Set(areas.map((a) => a.state))];
  const bookable = (a: Area) => a.is_open && a.is_active !== false;
  const openCount = areas.filter(bookable).length;

  return (
    <>
      <PageHeader
        title="Areas"
        subtitle="Every district in Malaysia. Customers can only book in open districts; elsewhere they see “Coming soon”. Suppliers may choose any district and get invitations once it opens."
      >
        <Badge value="open" label={`${openCount} of ${areas.length} open`} />
      </PageHeader>

      {states.map((state) => {
        const districts = areas.filter((a) => a.state === state);
        const open = districts.filter(bookable).length;
        const suppliers = districts.reduce((n, a) => n + (a.approved_suppliers_count ?? 0), 0);
        return (
          <Card key={state} className="overflow-hidden">
            <details open={open > 0} className="group">
              <summary className="flex cursor-pointer list-none flex-wrap items-center justify-between gap-3 p-5 hover:bg-[#F5F7F8]">
                <span className="flex items-center gap-2">
                  <span aria-hidden className="text-[#5B6B78] transition group-open:rotate-90">▸</span>
                  <h2 className="text-lg font-bold">{state}</h2>
                </span>
                <span className="text-sm text-[#5B6B78]">
                  {open} of {districts.length} open · {suppliers} approved supplier{suppliers === 1 ? "" : "s"}
                </span>
              </summary>
              <ul className="divide-y divide-[#EEF1F3] border-t border-[#EEF1F3] px-5">
                {districts.map((a) => (
                  <li key={a.id} className="flex flex-wrap items-center justify-between gap-3 py-2.5">
                    <div className="flex flex-wrap items-center gap-3 text-sm">
                      <span className={a.is_active ? "font-medium" : "text-[#8A99A6] line-through"}>{a.name}</span>
                      {!a.is_active ? (
                        <Badge value="hidden" label="Hidden" />
                      ) : (
                        <Badge value={a.is_open ? "open" : "coming_soon"} label={a.is_open ? "Open" : "Coming soon"} />
                      )}
                      <span className="text-xs text-[#5B6B78]">
                        {a.approved_suppliers_count ?? 0} approved supplier{a.approved_suppliers_count === 1 ? "" : "s"}
                      </span>
                    </div>
                    <div className="flex flex-wrap gap-2">
                      {a.is_active && (
                        <ActionButton
                          action={setAreaOpen.bind(null, a.id, !a.is_open)}
                          label={a.is_open ? `Close ${a.name}` : `Open ${a.name}`}
                          variant={a.is_open ? "secondary" : "primary"}
                          confirm={
                            a.is_open
                              ? `Close ${a.name}? Customers will see “Coming soon” and cannot make new bookings there. Bookings already made continue.`
                              : (a.approved_suppliers_count ?? 0) === 0
                                ? `Open ${a.name}? No approved supplier covers it yet, so bookings there will find no supplier.`
                                : undefined
                          }
                        />
                      )}
                      <ActionButton
                        action={setAreaActive.bind(null, a.id, !a.is_active)}
                        label={a.is_active ? "Hide" : "Show"}
                        variant="secondary"
                        confirm={a.is_active ? `Hide ${a.name}? It disappears from both apps and suppliers stop being matched to it.` : undefined}
                      />
                    </div>
                  </li>
                ))}
              </ul>
            </details>
          </Card>
        );
      })}

      <Card className="p-6">
        <h2 className="mb-1 font-bold">Add a district</h2>
        <p className="mb-4 text-sm text-[#5B6B78]">Only needed if a new district is gazetted. It starts as “Coming soon”.</p>
        <AddAreaForm action={createArea} states={states} />
      </Card>
    </>
  );
}
