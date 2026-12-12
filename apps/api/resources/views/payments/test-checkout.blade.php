<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <meta name="robots" content="noindex">
    <title>Test payment · NAKservis!</title>
    <style>
        body { margin: 0; font-family: system-ui, -apple-system, "Segoe UI", sans-serif; background: #F5F7F8; color: #0F2A3D; }
        main { max-width: 420px; margin: 0 auto; padding: 24px 16px; }
        .banner { background: #FDF1D8; color: #7A4F00; border-radius: 12px; padding: 12px 14px; font-size: 14px; line-height: 1.45; }
        .card { background: #fff; border: 1px solid #E3E7EB; border-radius: 16px; padding: 20px; margin-top: 16px; }
        .muted { color: #5B6B78; font-size: 14px; }
        .amount { font-size: 32px; font-weight: 800; margin: 6px 0 2px; }
        button { width: 100%; height: 48px; border-radius: 12px; font-size: 16px; font-weight: 700; cursor: pointer; margin-top: 12px; }
        .pay { background: #0B7A65; color: #fff; border: 0; }
        .fail { background: #fff; color: #B42318; border: 1px solid #B42318; }
        .ok { color: #075C4C; } .bad { color: #912018; }
        h1 { font-size: 20px; margin: 0 0 4px; }
    </style>
</head>
<body>
<main>
    <p class="banner" role="note"><strong>Test payment.</strong> No real money moves. This page stands in for the bank or eWallet until NAKservis! connects a payment provider.</p>
    <div class="card">
        <div class="muted">{{ $methodLabel }} · booking {{ $payment->booking?->reference }}</div>
        <div class="amount">RM {{ number_format($payment->amount_sen / 100, 2) }}</div>
        <div class="muted">Pay to NAKservis! Sdn Bhd (test)</div>

        @if (! $done)
            <form method="post" action="{{ request()->fullUrl() }}">
                @csrf
                <button class="pay" name="outcome" value="paid">Pay RM {{ number_format($payment->amount_sen / 100, 2) }} (test)</button>
                <button class="fail" name="outcome" value="failed">Cancel payment (test)</button>
            </form>
        @elseif (in_array($payment->status->value, ['paid'], true))
            <h1 class="ok" style="margin-top:16px">Payment successful</h1>
            <p class="muted">Reference {{ $payment->provider_ref }}. Go back to the NAKservis! app: your supplier can now start the job.</p>
        @elseif ($payment->status->value === 'refund_due')
            <h1 class="bad" style="margin-top:16px">Payment received, but the quotation changed</h1>
            <p class="muted">NAKservis! will refund this payment. Go back to the app.</p>
        @else
            <h1 class="bad" style="margin-top:16px">Payment not completed</h1>
            <p class="muted">{{ $payment->failure_reason }} Go back to the NAKservis! app to try again.</p>
        @endif
    </div>
</main>
</body>
</html>
