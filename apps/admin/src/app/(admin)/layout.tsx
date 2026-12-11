import { Suspense } from "react";
import { redirect } from "next/navigation";
import { logout } from "@/app/actions";
import { hasSession } from "@/lib/api";
import { NavLinks } from "@/components/nav";

// Every admin page is per-user and read at request time.
export const instant = false;

async function SessionGate({ children }: { children: React.ReactNode }) {
  if (!(await hasSession())) redirect("/login");
  return <>{children}</>;
}

export default function AdminLayout({ children }: LayoutProps<"/">) {
  return (
    <div className="flex min-h-screen flex-wrap">
      <aside className="flex max-w-full flex-[1_1_240px] flex-col gap-6 bg-[#0F2A3D] px-4 py-6 text-white">
        <div className="px-3 text-xl font-extrabold tracking-tight">
          NAK<span className="text-[#3FD0A6]">servis!</span> <span className="text-xs font-semibold text-[#B9C7D2]">Admin</span>
        </div>
        <Suspense>
          <NavLinks />
        </Suspense>
        <form action={logout} className="mt-auto">
          <button className="flex h-11 w-full items-center rounded-xl px-3 text-left text-sm font-semibold text-[#B9C7D2] hover:bg-white/10 hover:text-white">
            Sign out
          </button>
        </form>
      </aside>
      <main className="flex min-w-0 flex-[999_1_560px] flex-col gap-6 px-6 py-8 md:px-10">
        <Suspense fallback={<p className="text-sm text-[#5B6B78]">Loading…</p>}>
          <SessionGate>{children}</SessionGate>
        </Suspense>
      </main>
    </div>
  );
}
