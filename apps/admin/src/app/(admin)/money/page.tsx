import Link from "next/link";
import type { Metadata } from "next";
import { api } from "@/lib/api";
import { markPayoutPaid, markRefunded } from "@/app/actions";
import type { Paginated, Payment, Payout } from "@/lib/types";
import { ReferenceForm } from "@/components/forms";
import { Badge, Card, PageHeader, formatDate, formatDay, formatRM, paymentMethods } from "@/components/ui";

// Live, per-admin data: always fetched fresh (loading.tsx shows while it loads).
export const instant = false;

export const metadata: Metadata = { title: "Payouts & refunds" };

export default async function MoneyPage({ searchParams }: PageProps<"/money">) {
  const sp = await searchParams;
  const history = sp.show === "history";
  const [payouts, refunds] = await Promise.all([
    api<Paginated<Payout>>(`/admin/payouts?status=${history ? "paid" : "due"}`),
    api<Paginated<Payment>>(`/admin/payments?status=${history ? "refunded" : "refund_due"}`),
  ]);
  const totalDue = payouts.data.reduce((n, p) => n + p.net_sen, 0);

  return (
    <>
      <PageHeader
        title="Payouts & refunds"
        subtitle="Customers pay in the app by FPX or Touch 'n Go only. NAKservis holds the money until the job is done, then transfers the supplier's share."
      >
        <Link href={history ? "/money" : "/money?show=history"} className="text-sm font-semibold text-[#0B7A65]">
          {history ? "← To do" : "History →"}
        </Link>
      </PageHeader>

      <Card className="overflow-x-auto">
        <div className="flex flex-wrap items-baseline justify-between gap-2 p-5 pb-3">
          <h2 className="font-bold">{history ? "Payouts made" : "Supplier payouts due"}</h2>
          {!history && payouts.data.length > 0 && <span className="text-sm text-[#5B6B78]">Total {formatRM(totalDue)}</span>}
        </div>
        {payouts.data.length === 0 ? (
          <p className="px-5 pb-6 text-sm text-[#5B6B78]">{history ? "No payouts made yet." : "Nothing due. Payouts appear here when a supplier marks a paid job as done."}</p>
        ) : (
          <table className="w-full border-collapse text-left text-sm">
            <thead>
              <tr className="border-y border-[#E3E7EB] text-xs text-[#5B6B78]">
                <th className="px-4 py-3 font-bold">Supplier</th>
                <th className="px-4 py-3 font-bold">Bank account</th>
                <th className="px-4 py-3 font-bold">Booking</th>
                <th className="px-4 py-3 font-bold">Paid by customer</th>
                <th className="px-4 py-3 font-bold">Commission</th>
                <th className="px-4 py-3 font-bold">Transfer</th>
                <th className="px-4 py-3 font-bold">{history ? "Paid" : "Due by"}</th>
                <th className="px-4 py-3 font-bold">{history ? "Reference" : "Bank transfer reference"}</th>
              </tr>
            </thead>
            <tbody>
              {payouts.data.map((p) => (
                <tr key={p.id} className="border-b border-[#EEF1F3] align-top last:border-0">
                  <td className="px-4 py-3">
                    <Link href={`/suppliers/${p.supplier.id}`} className="font-bold text-[#0B7A65] hover:underline">{p.supplier.business_name ?? "—"}</Link>
                  </td>
                  <td className="px-4 py-3">
                    {p.supplier.bank_name ? (
                      <>
                        <div className="font-medium">{p.supplier.bank_name}</div>
                        <div className="font-mono text-xs">{p.supplier.bank_account_number}</div>
                        <div className="text-xs text-[#5B6B78]">{p.supplier.bank_account_holder}</div>
                      </>
                    ) : <span className="text-[#912018]">Not added: ask the supplier</span>}
                  </td>
                  <td className="whitespace-nowrap px-4 py-3">
                    <Link href={`/bookings/${p.booking.id}`} className="font-semibold text-[#0B7A65] hover:underline">{p.booking.reference}</Link>
                  </td>
                  <td className="whitespace-nowrap px-4 py-3">{formatRM(p.gross_sen)}</td>
                  <td className="whitespace-nowrap px-4 py-3">{formatRM(p.commission_sen)}</td>
                  <td className="whitespace-nowrap px-4 py-3 font-bold">{formatRM(p.net_sen)}</td>
                  <td className="whitespace-nowrap px-4 py-3">{history ? formatDate(p.paid_at) : formatDay(p.due_by)}</td>
                  <td className="px-4 py-3">
                    {history ? p.reference : <ReferenceForm action={markPayoutPaid.bind(null, p.id)} label="Mark paid" placeholder="e.g. IBG ref" />}
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        )}
      </Card>

      <Card className="overflow-x-auto">
        <div className="p-5 pb-3">
          <h2 className="font-bold">{history ? "Refunds made" : "Refunds to make"}</h2>
          {!history && <p className="mt-1 text-sm text-[#5B6B78]">Make the refund in the payment provider&rsquo;s dashboard, then record its reference here.</p>}
        </div>
        {refunds.data.length === 0 ? (
          <p className="px-5 pb-6 text-sm text-[#5B6B78]">{history ? "No refunds made yet." : "No refunds to make."}</p>
        ) : (
          <table className="w-full border-collapse text-left text-sm">
            <thead>
              <tr className="border-y border-[#E3E7EB] text-xs text-[#5B6B78]">
                <th className="px-4 py-3 font-bold">Booking</th>
                <th className="px-4 py-3 font-bold">Amount</th>
                <th className="px-4 py-3 font-bold">Method</th>
                <th className="px-4 py-3 font-bold">Provider reference</th>
                <th className="px-4 py-3 font-bold">Reason</th>
                <th className="px-4 py-3 font-bold">{history ? "Refund reference" : "Record refund"}</th>
              </tr>
            </thead>
            <tbody>
              {refunds.data.map((p) => (
                <tr key={p.id} className="border-b border-[#EEF1F3] align-top last:border-0">
                  <td className="whitespace-nowrap px-4 py-3">
                    <Link href={`/bookings/${p.booking.id}`} className="font-semibold text-[#0B7A65] hover:underline">{p.booking.reference}</Link>
                    <div className="mt-1"><Badge value={p.booking.status} /></div>
                  </td>
                  <td className="whitespace-nowrap px-4 py-3 font-bold">{formatRM(p.amount_sen)}</td>
                  <td className="px-4 py-3">{paymentMethods[p.method ?? ""] ?? "—"}</td>
                  <td className="px-4 py-3 font-mono text-xs">{p.provider_ref ?? "—"}</td>
                  <td className="px-4 py-3 text-xs">{p.failure_reason ?? (p.booking.status === "cancelled" ? "Booking cancelled after payment" : "—")}</td>
                  <td className="px-4 py-3">
                    {history ? p.refund_reference : <ReferenceForm action={markRefunded.bind(null, p.id)} label="Mark refunded" placeholder="Refund ref" />}
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        )}
      </Card>
    </>
  );
}
