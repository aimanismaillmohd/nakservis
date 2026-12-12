export type Paginated<T> = {
  data: T[];
  meta: { current_page: number; last_page: number; total: number };
};

export type Service = {
  id: string;
  category_id: string;
  name: string;
  slug: string;
  description: string | null;
  sort_order: number;
  is_active?: boolean;
  category?: Category;
};

export type Category = {
  id: string;
  name: string;
  slug: string;
  description: string | null;
  icon: string | null;
  sort_order: number;
  is_active?: boolean;
  services_count?: number;
  services?: Service[];
};

export type VerificationStatus = "draft" | "pending" | "approved" | "rejected" | "suspended";

export type SupplierProfile = {
  id: string;
  business_name: string | null;
  business_type: "individual" | "company" | null;
  ssm_number: string | null;
  contact_name: string | null;
  service_area: string | null;
  bio: string | null;
  team_size: number | null;
  payout_percent?: number;
  verification_status: VerificationStatus;
  submitted_at: string | null;
  verified_at: string | null;
  rejection_reason: string | null;
  phone?: string;
  services?: Service[];
  availability?: { day_of_week: number; start_time: string; end_time: string }[];
  areas?: Area[];
  rating?: { average: number | null; count: number };
  bank_account?: { bank_name: string; account_holder: string; account_number_last4: string } | null;
};

export type Area = {
  id: string;
  state: string;
  name: string;
  slug: string;
  is_open: boolean;
  sort_order?: number;
  is_active?: boolean;
  approved_suppliers_count?: number;
};

export type BookingStatus = "matching" | "accepted" | "in_progress" | "completed" | "no_supplier" | "cancelled";

export type PaymentMethod = "fpx" | "tng";
export type PaymentStatus = "pending" | "paid" | "failed" | "refund_due" | "refunded";

export type BookingPayment = {
  id: string;
  status: PaymentStatus;
  method: PaymentMethod | null;
  amount_sen: number;
  paid_at: string | null;
  failure_reason: string | null;
  refund_reference: string | null;
};

export type Payment = BookingPayment & {
  provider: string;
  provider_ref: string | null;
  refunded_at: string | null;
  created_at: string;
  booking: { id: string; reference: string; status: BookingStatus };
};

export type Payout = {
  id: string;
  status: "due" | "paid";
  gross_sen: number;
  commission_sen: number;
  net_sen: number;
  due_by: string;
  paid_at: string | null;
  reference: string | null;
  booking: { id: string; reference: string; completed_at: string | null };
  supplier: { id: string; business_name: string | null; bank_name: string | null; bank_account_holder: string | null; bank_account_number: string | null };
};

export type Quotation = {
  id: string;
  status: "pending" | "approved" | "declined" | "replaced" | "withdrawn";
  items: { description: string; quantity: number; unit_price_sen: number; amount_sen: number }[];
  total_sen: number;
  note: string | null;
  sent_at: string;
  responded_at: string | null;
  decline_reason: string | null;
};

export type BookingInvitation = {
  id: string;
  status: "pending" | "accepted" | "declined" | "expired" | "withdrawn";
  supplier: { id: string; business_name: string | null };
  sent_at: string;
  expires_at: string;
  responded_at: string | null;
  decline_reason: string | null;
};

export type Booking = {
  id: string;
  reference: string;
  status: BookingStatus;
  service?: Service;
  area?: Area;
  address: string;
  preferred_date: string;
  notes: string | null;
  visit_time: string | null;
  supplier?: { id: string; business_name: string | null; contact_name: string | null; phone: string | null };
  customer?: { name: string | null; phone: string | null };
  invitations?: BookingInvitation[];
  quotations?: Quotation[];
  review?: { rating: number; comment: string | null; created_at: string } | null;
  final_amount_sen: number | null;
  payment?: BookingPayment | null;
  payout?: {
    id: string; status: "due" | "paid"; gross_sen: number; commission_sen: number; net_sen: number;
    due_by: string | null; paid_at: string | null; reference: string | null;
  } | null;
  created_at: string;
  accepted_at: string | null;
  started_at: string | null;
  completed_at: string | null;
  cancelled_at: string | null;
  cancelled_by: "customer" | "admin" | null;
  cancel_reason: string | null;
};

export type User = {
  id: string;
  name: string | null;
  phone: string | null;
  email: string | null;
  role: "customer" | "supplier" | "admin";
  status: "active" | "suspended";
  customer_profile?: { full_name: string | null } | null;
  supplier_profile?: SupplierProfile | null;
  created_at: string;
};

/** Result returned by every server action to its form. */
export type ActionState = { ok?: boolean; error?: string; message?: string };
