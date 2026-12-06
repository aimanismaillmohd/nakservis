import type { Metadata } from "next";
import { api } from "@/lib/api";
import { createCategory, createService, setCategoryActive, setServiceActive } from "@/app/actions";
import type { Category } from "@/lib/types";
import { ActionButton, AddCategoryForm, AddServiceForm } from "@/components/forms";
import { Badge, Card, PageHeader } from "@/components/ui";

// Live, per-admin data: always fetched fresh (loading.tsx shows while it loads).
export const instant = false;

export const metadata: Metadata = { title: "Service catalogue" };

export default async function CataloguePage() {
  const { data: categories } = await api<{ data: Category[] }>("/admin/categories");

  return (
    <>
      <PageHeader
        title="Service catalogue"
        subtitle="What customers can book. Hidden items disappear from the apps but are never deleted, so past bookings stay valid."
      />

      <div className="flex flex-wrap gap-6">
        <Card className="flex-[1_1_380px] p-6">
          <h2 className="mb-4 font-bold">Add a category</h2>
          <AddCategoryForm action={createCategory} />
        </Card>
        <Card className="flex-[1_1_380px] p-6">
          <h2 className="mb-4 font-bold">Add a service</h2>
          <AddServiceForm action={createService} categories={categories} />
        </Card>
      </div>

      <div className="flex flex-col gap-4">
        {categories.map((c) => (
          <Card key={c.id} className="p-5">
            <div className="flex flex-wrap items-center justify-between gap-3">
              <div className="flex items-center gap-3">
                <h2 className="text-lg font-bold">{c.name}</h2>
                <Badge value={c.is_active ? "active" : "hidden"} label={c.is_active ? "Shown" : "Hidden"} />
              </div>
              <ActionButton
                action={setCategoryActive.bind(null, c.id, !c.is_active)}
                label={c.is_active ? "Hide category" : "Show category"}
                variant="secondary"
                confirm={c.is_active ? `Hide ${c.name}? Customers will no longer see it or its services.` : undefined}
              />
            </div>
            {c.description && <p className="mt-1 text-sm text-[#5B6B78]">{c.description}</p>}
            <ul className="mt-4 divide-y divide-[#EEF1F3] border-t border-[#EEF1F3]">
              {(c.services ?? []).map((s) => (
                <li key={s.id} className="flex flex-wrap items-center justify-between gap-3 py-2.5">
                  <div className="flex items-center gap-3 text-sm">
                    <span className={s.is_active ? "font-medium" : "text-[#8A99A6] line-through"}>{s.name}</span>
                    {!s.is_active && <Badge value="hidden" label="Hidden" />}
                  </div>
                  <ActionButton
                    action={setServiceActive.bind(null, s.id, !s.is_active)}
                    label={s.is_active ? "Hide" : "Show"}
                    variant="secondary"
                  />
                </li>
              ))}
              {(c.services ?? []).length === 0 && <li className="py-3 text-sm text-[#5B6B78]">No services yet.</li>}
            </ul>
          </Card>
        ))}
      </div>
    </>
  );
}
