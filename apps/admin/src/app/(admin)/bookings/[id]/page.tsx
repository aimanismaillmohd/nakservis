import Link from "next/link";
import { notFound } from "next/navigation";
import { api, ApiError } from "@/lib/api";
import { cancelBooking } from "@/app/actions";
import type { Booking } from "@/lib/types";
import { CancelBookingForm } from "@/components/forms";
import { Badge, Card, Notice, PageHeader, formatDate, formatDay, formatRM, paymentMethods, statusLabels } from "@/components/ui";

// Live, per-admin data: always fetched fresh (loading.tsx shows while it loads).
export const instant = false;

export default async function BookingPage({ params }: PageProps<"/bookings/[id]">) {
  const { id } = await params;
  let b: Booking;
  try {
    b = (await api<{ data: Booking }>(`/admin/bookings/${encodeURIComponent(id)}`)).data;
  } catch (e) {
    if (e instanceof ApiError && (e.status === 404 || e.status === 422)) notFound();
    throw e;
  }

  const rows: [string, string | null | undefined][] = [
    ["Service", b.service ? `${b.service.category?.name ? `${b.service.category.name} · ` : ""}${b.service.name}` : null],
    ["Preferred date", formatDay(b.preferred_date)],
    ["Visit time", b.visit_time],
    ["Area", b.area ? `${b.area.name}, ${b.area.state}` : null],
    ["Address", b.address],
    ["Customer note", b.notes],
    ["Customer", b.customer ? `${b.customer.name ?? "—"} · ${b.customer.phone ?? ""}` : null],
    ["Supplier", b.supplier ? `${b.supplier.business_name ?? "—"} · ${b.supplier.contact_name ?? ""} · ${b.supplier.phone ?? ""}` : null],
    ["Booked", formatDate(b.created_at)],
    ["Accepted", formatDate(b.accepted_at)],
    ["Started", formatDate(b.started_at)],
    ["Completed", formatDate(b.completed_at)],
    ["Payment", b.payment ? `${formatRM(b.payment.amount_sen)} · ${paymentMethods[b.payment.method ?? ""] ?? "—"} · ${statusLabels[b.payment.status] ?? b.payment.status}${b.payment.paid_at ? ` · ${formatDate(b.payment.paid_at)}` : ""}` : null],
    ["Supplier payout", b.payout ? `${formatRM(b.payout.net_sen)} (commission ${formatRM(b.payout.commission_sen)}) · ${b.payout.status === "paid" ? `paid ${formatDate(b.payout.paid_at)}${b.payout.reference ? `, ref ${b.payout.reference}` : ""}` : `due by ${formatDay(b.payout.due_by)}`}` : null],
  ];

  return (
    <>
      <Link href="/bookings" className="text-sm font-semibold text-[#0B7A65]">← All bookings</Link>
      <PageHeader title={b.reference} subtitle="Booking">
        <Badge value={b.status} label={statusLabels[b.status]} />
      </PageHeader>

      {b.status === "cancelled" && (
        <Notice tone="error">
          Cancelled by {b.cancelled_by ?? "—"} on {formatDate(b.cancelled_at)}{b.cancel_reason ? `: ${b.cancel_reason}` : "."}
        </Notice>
      )}
      {b.status === "no_supplier" && (
        <Notice tone="error">No supplier took this booking. Consider recruiting suppliers for this service and area.</Notice>
      )}

      <div className="flex flex-wrap gap-6">
        <Card className="flex-[2_1_420px] p-6">
          <h2 className="mb-4 font-bold">Details</h2>
          <dl className="grid grid-cols-[minmax(120px,160px)_1fr] gap-x-4 gap-y-3 text-sm">
            {rows.map(([label, value]) => (
              <div key={label} className="contents">
                <dt className="text-[#5B6B78]">{label}</dt>
                <dd className="whitespace-pre-line font-medium">{value || "—"}</dd>
              </div>
            ))}
          </dl>

          <h2 className="mb-3 mt-8 font-bold">Quotations</h2>
          {b.quotations?.length ? (
            <ol className="flex flex-col gap-3 text-sm">
              {b.quotations.map((q) => (
                <li key={q.id} className="rounded-xl border border-[#E3E7EB] p-3">
                  <div className="flex flex-wrap items-center justify-between gap-2">
                    <span className="font-semibold">{formatRM(q.total_sen)}</span>
                    <Badge value={q.status} label={statusLabels[q.status]} />
                  </div>
                  <table className="mt-2 w-full text-xs">
                    <tbody>
                      {q.items.map((it, i) => (
                        <tr key={i}>
                          <td className="py-0.5 pr-2">{it.description}</td>
                          <td className="whitespace-nowrap py-0.5 pr-2 text-[#5B6B78]">{it.quantity} × {formatRM(it.unit_price_sen)}</td>
                          <td className="whitespace-nowrap py-0.5 text-right">{formatRM(it.amount_sen)}</td>
                        </tr>
                      ))}
                    </tbody>
                  </table>
                  {q.note && <div className="mt-1 text-xs">Note: {q.note}</div>}
                  <div className="mt-1 text-xs text-[#5B6B78]">
                    Sent {formatDate(q.sent_at)}{q.responded_at ? ` · answered ${formatDate(q.responded_at)}` : ""}
                  </div>
                  {q.decline_reason && <div className="mt-1 text-xs">Customer&rsquo;s reason: {q.decline_reason}</div>}
                </li>
              ))}
            </ol>
          ) : <p className="text-sm text-[#5B6B78]">{b.status === "accepted" ? "The supplier has not sent a quotation yet." : "None."}</p>}

          {b.review && (
            <>
              <h2 className="mb-3 mt-8 font-bold">Customer rating</h2>
              <p className="text-sm">
                <span aria-label={`${b.review.rating} out of 5`} className="text-[#E8A317]">{"★".repeat(b.review.rating)}{"☆".repeat(5 - b.review.rating)}</span>
                {b.review.comment && <span className="ml-2">“{b.review.comment}”</span>}
              </p>
            </>
          )}

          <h2 className="mb-3 mt-8 font-bold">Suppliers invited</h2>
          {b.invitations?.length ? (
            <ol className="flex flex-col gap-3 text-sm">
              {b.invitations.map((inv, i) => (
                <li key={inv.id} className="rounded-xl border border-[#E3E7EB] p-3">
                  <div className="flex flex-wrap items-center justify-between gap-2">
                    <span className="font-semibold">
                      {i + 1}.{" "}
                      <Link href={`/suppliers/${inv.supplier.id}`} className="text-[#0B7A65] hover:underline">
                        {inv.supplier.business_name ?? "Unnamed supplier"}
                      </Link>
                    </span>
                    <Badge value={inv.status} label={statusLabels[inv.status]} />
                  </div>
                  <div className="mt-1 text-xs text-[#5B6B78]">
                    Sent {formatDate(inv.sent_at)} · {inv.responded_at ? `answered ${formatDate(inv.responded_at)}` : `expires ${formatDate(inv.expires_at)}`}
                  </div>
                  {inv.decline_reason && <div className="mt-1 text-xs">Reason: {inv.decline_reason}</div>}
                </li>
              ))}
            </ol>
          ) : <p className="text-sm text-[#5B6B78]">No supplier matched this booking.</p>}
        </Card>

        <Card className="flex flex-[1_1_300px] flex-col gap-4 self-start p-6">
          <h2 className="font-bold">Cancel</h2>
          {b.status === "matching" || b.status === "accepted" || b.status === "in_progress" ? (
            <>
              <p className="text-sm text-[#5B6B78]">
                {b.payment?.status === "paid"
                  ? "The customer has paid. Cancelling marks the payment for refund: make the refund in the payment provider's dashboard, then record it on Payouts & refunds."
                  : "Cancelling stops matching and tells the customer and any confirmed supplier."}
              </p>
              <CancelBookingForm action={cancelBooking.bind(null, b.id)} />
            </>
          ) : (
            <p className="text-sm text-[#5B6B78]">This booking is {statusLabels[b.status]?.toLowerCase() ?? b.status} and cannot be cancelled.</p>
          )}
        </Card>
      </div>
    </>
  );
}
