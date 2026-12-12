import 'package:nakservis_core/nakservis_core.dart';

/// Answers to suppliers' common questions. Keep in step with the rules in docs/decisions.
List<Faq> supplierFaqs({num payoutPercent = 75}) {
  final share = payoutPercent.toStringAsFixed(0);
  final commission = (100 - payoutPercent).toStringAsFixed(0);
  return [
    (
      question: tr('How do invitations work?'),
      answer: tr(
        'When a customer books a service in an area you cover, it is offered to one supplier at a time. You have 2 hours to accept (choosing a visit time within your working hours) or decline. After that it goes to another supplier.',
      ),
    ),
    (
      question: tr('Why am I not getting invitations?'),
      answer: tr(
        'Check that your business is verified, that you cover districts that are open (not "Coming soon"), that you offer the service, and that your working hours include the customer\'s date.',
      ),
    ),
    (
      question: tr('How do I get paid?'),
      answer: tr(
        "Customers pay in the app (FPX or Touch 'n Go) before you start. After you mark the job as done, NAKservis! transfers your {0}% to your bank account within 3 working days. See Earnings for every payout.",
        [share],
      ),
    ),
    (
      question: tr('What is the commission?'),
      answer: tr('{0}% of what the customer pays. You receive {1}%. The quotation screen shows your share.', [
        commission,
        share,
      ]),
    ),
    (
      question: tr('Can I take cash?'),
      answer: tr(
        'No. All payment is in the app, so both you and the customer are protected. Start work only after the job shows as paid.',
      ),
    ),
    (
      question: tr('Can I change my quotation?'),
      answer: tr(
        'Yes, send a new one any time before the customer pays; it replaces the old one. While the customer is paying it is locked.',
      ),
    ),
    (
      question: tr('What if the customer cancels?'),
      answer: tr(
        'Customers can cancel only before they pay. After payment, only NAKservis! can cancel, and you are told in the app.',
      ),
    ),
  ];
}
