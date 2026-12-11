import type { Metadata } from "next";
import { api } from "@/lib/api";
import { createArea, setAreaActive } from "@/app/actions";
import type { Area } from "@/lib/types";
import { ActionButton, AddAreaForm } from "@/components/forms";
import { Badge, Card, PageHeader } from "@/components/ui";

// Live, per-admin data: always fetched fresh (loading.tsx shows while it loads).
export const instant = false;

export const metadata: Metadata = { title: "Areas" };

export default async function AreasPage() {
  const { data: areas } = await api<{ data: Area[] }>("/admin/areas");
  const states = [...new Set(areas.map((a) => a.state))];

  return (
    <>
      <PageHeader
        title="Areas"
        subtitle="Customers pick one area when booking; suppliers tick the areas they cover. Hidden areas disappear from the apps but are never deleted."
      />

      <Card className="p-6">
        <h2 className="mb-4 font-bold">Add an area</h2>
        <AddAreaForm action={createArea} states={states} />
      </Card>

      {states.map((state) => (
        <Card key={state} className="p-5">
          <h2 className="text-lg font-bold">{state}</h2>
          <ul className="mt-3 divide-y divide-[#EEF1F3] border-t border-[#EEF1F3]">
            {areas.filter((a) => a.state === state).map((a) => (
              <li key={a.id} className="flex flex-wrap items-center justify-between gap-3 py-2.5">
                <div className="flex items-center gap-3 text-sm">
                  <span className={a.is_active ? "font-medium" : "text-[#8A99A6] line-through"}>{a.name}</span>
                  {!a.is_active && <Badge value="hidden" label="Hidden" />}
                </div>
                <ActionButton
                  action={setAreaActive.bind(null, a.id, !a.is_active)}
                  label={a.is_active ? `Hide ${a.name}` : `Show ${a.name}`}
                  variant="secondary"
                  confirm={a.is_active ? `Hide ${a.name}? Customers can no longer book there and suppliers stop being matched to it.` : undefined}
                />
              </li>
            ))}
          </ul>
        </Card>
      ))}
    </>
  );
}
