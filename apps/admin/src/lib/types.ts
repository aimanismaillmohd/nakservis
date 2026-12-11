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
  verification_status: VerificationStatus;
  submitted_at: string | null;
  verified_at: string | null;
  rejection_reason: string | null;
  phone?: string;
  services?: Service[];
  availability?: { day_of_week: number; start_time: string; end_time: string }[];
  areas?: Area[];
  rating?: { average: number | null; count: number };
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
