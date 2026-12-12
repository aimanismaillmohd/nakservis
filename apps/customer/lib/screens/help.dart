import 'package:nakservis_core/nakservis_core.dart';

/// Answers to customers' common questions. Keep in step with the rules in docs/decisions.
const List<Faq> customerFaqs = [
  (
    question: 'How do I pay?',
    answer:
        "In the app only, by FPX online banking or Touch 'n Go eWallet. There is no cash. You pay when you accept "
        "the supplier's quotation. NAKservis! keeps the money safe and pays the supplier only after the job is done.",
  ),
  (
    question: 'When does the supplier come?',
    answer:
        'When a supplier accepts your booking, they choose a visit time on your preferred date. You see it on the '
        'booking, with their name and phone number.',
  ),
  (
    question: 'Can I cancel a booking?',
    answer:
        'Yes, from the booking, until you pay for the quotation. After you have paid, contact NAKservis! support. '
        'If NAKservis! cancels a paid booking, the full amount is refunded to you.',
  ),
  (
    question: 'What if no supplier is available?',
    answer:
        'Your booking is offered to verified suppliers one at a time. If none can take it, you are told and can '
        'tap "Try another date": your address and note are filled in for you.',
  ),
  (
    question: 'Who are the suppliers?',
    answer:
        'Businesses checked by NAKservis! before they get any jobs (companies with their SSM registration). '
        'After each job, customers rate them from 1 to 5 stars.',
  ),
  (
    question: 'Why is my district "Coming soon"?',
    answer: 'We open districts one by one as we sign up enough suppliers there. Please check again later.',
  ),
];
