import type { Metadata } from "next";
import { Suspense } from "react";
import { login } from "@/app/actions";
import { LoginForm } from "@/components/forms";

export const metadata: Metadata = { title: "Sign in" };

async function Form({ searchParams }: { searchParams: PageProps<"/login">["searchParams"] }) {
  const { expired } = await searchParams;
  return <LoginForm action={login} notice={expired ? "Your session ended. Please sign in again." : undefined} />;
}

export default function LoginPage({ searchParams }: PageProps<"/login">) {
  return (
    <main className="flex min-h-screen items-center justify-center p-6">
      <div className="w-full max-w-sm rounded-2xl border border-[#E3E7EB] bg-white p-8">
        <div className="text-2xl font-extrabold tracking-tight">NAK<span className="text-[#0B7A65]">servis!</span></div>
        <h1 className="mt-1 text-sm font-semibold text-[#5B6B78]">Admin dashboard</h1>
        <div className="mt-6">
          <Suspense fallback={<div className="h-56" />}>
            <Form searchParams={searchParams} />
          </Suspense>
        </div>
      </div>
    </main>
  );
}
