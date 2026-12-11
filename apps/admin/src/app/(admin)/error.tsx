"use client";

export default function AdminError({ error, reset }: { error: Error; reset: () => void }) {
  return (
    <div className="flex flex-col items-start gap-3 rounded-2xl border border-[#E3E7EB] bg-white p-6">
      <h1 className="text-lg font-bold">Something went wrong</h1>
      <p className="text-sm text-[#5B6B78]">{error.message || "The page could not be loaded."}</p>
      <button onClick={reset} className="inline-flex h-11 items-center rounded-xl bg-[#0B7A65] px-4 text-sm font-bold text-white">Try again</button>
    </div>
  );
}
