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
