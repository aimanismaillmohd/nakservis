"use client";

import Link from "next/link";
import { usePathname } from "next/navigation";

const links = [
  { href: "/", label: "Overview" },
  { href: "/bookings", label: "Bookings" },
  { href: "/money", label: "Payouts & refunds" },
  { href: "/suppliers", label: "Supplier verification" },
  { href: "/catalogue", label: "Service catalogue" },
  { href: "/areas", label: "Areas" },
  { href: "/users", label: "Users" },
];

export function NavLinks() {
  const path = usePathname();
  return (
    <nav aria-label="Main" className="flex flex-col gap-1">
      {links.map((l) => {
        const active = l.href === "/" ? path === "/" : path.startsWith(l.href);
        return (
          <Link
            key={l.href}
            href={l.href}
            aria-current={active ? "page" : undefined}
            className={`flex h-11 items-center rounded-xl px-3 text-sm font-semibold text-white ${active ? "bg-[#1F4A66]" : "hover:bg-white/10"}`}
          >
            {l.label}
          </Link>
        );
      })}
    </nav>
  );
}
