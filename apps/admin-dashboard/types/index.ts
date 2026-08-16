// src/types/index.ts

export type UserRole      = 'BUYER' | 'SELLER' | 'ADMIN';
export type UserStatus    = 'ACTIVE' | 'INACTIVE' | 'SUSPENDED';
export type ShopStatus    = 'PENDING' | 'APPROVED' | 'SUSPENDED' | 'REJECTED';
export type ProductStatus = 'DRAFT' | 'PENDING' | 'APPROVED' | 'REJECTED' | 'OUT_OF_STOCK' | 'SUSPENDED';
export type OrderStatus   =
  | 'PENDING' | 'CONFIRMED' | 'PROCESSING'
  | 'SHIPPED' | 'DELIVERED' | 'CANCELLED' | 'REFUNDED';
export type TransactionStatus = 'PENDING' | 'SUCCESS' | 'FAILED' | 'REFUNDED';
export type PaymentMethod     = 'TMONEY' | 'FLOOZ' | 'STRIPE';
export type PaymentStatus     = 'PENDING' | 'SUCCESS' | 'FAILED' | 'REFUNDED';
export type NotificationType  =
  | 'ORDER_PLACED' | 'ORDER_CONFIRMED' | 'ORDER_CANCELLED'
  | 'ORDER_SHIPPED' | 'ORDER_DELIVERED'
  | 'NEW_ORDER_RECEIVED' | 'PRODUCT_LOW_STOCK'
  | 'SHOP_APPROVED' | 'SHOP_SUSPENDED' | 'SHOP_REJECTED'
  | 'PAYMENT_SUCCESS' | 'PAYMENT_FAILED'
  | 'PROMOTION' | 'SYSTEM';

// ─── Réponse API standard ─────────────────────────────────────────────────────
export interface ApiResponse<T> {
  success:   boolean;
  message:   string;
  data:      T;
  timestamp: string;
}

export interface PageResponse<T> {
  content:          T[];
  totalElements:    number;
  totalPages:       number;
  number:           number;
  size:             number;
  first:            boolean;
  last:             boolean;
  numberOfElements: number;
}

// ─── Auth ─────────────────────────────────────────────────────────────────────
export interface LoginRequest {
  email:    string;
  password: string;
}

export interface AuthResponse {
  token:     string;
  tokenType: string;
  userId:    string;
  name:      string;
  email:     string;
  role:      UserRole;
}

// ─── User ─────────────────────────────────────────────────────────────────────
export interface User {
  id:        string;
  name:      string;
  email:     string;
  phone?:    string;
  role:      UserRole;
  status:    UserStatus;
  createdAt: string;
  updatedAt: string;
}

// ─── Shop ─────────────────────────────────────────────────────────────────────
export interface Shop {
  id:          string;
  sellerId:    string;
  sellerName:  string;
  name:        string;
  description: string;
  logoUrl?:    string;
  bannerUrl?:  string;
  status:      ShopStatus;
  createdAt:   string;
  updatedAt:   string;
}

// Product
export interface Product {
  id:               string;
  name:             string;
  description:      string;
  price:            number;
  discountPrice?:   number;
  effectivePrice:   number;
  stockQuantity:    number;
  status:           ProductStatus;
  shopId:           string;
  shopName:         string;
  sellerId?: string;      // ← ajouter (optionnel)
  sellerName?: string;    // ← ajouter
  sellerEmail?: string; 
  categoryId:       string;
  categoryName:     string;
  primaryImageUrl?: string;
  createdAt:        string;
  updatedAt:        string;
}

// Order
// Aligné avec AdminOrderDto.java
export interface Order {
  id:              string;
  buyerId:         string;
  buyerName:       string;
  buyerEmail:      string;
  status:          OrderStatus;
  totalAmount:     number;
  itemCount:       number;
  shippingAddress: string;
  note?:           string;
  createdAt:       string;
  updatedAt:       string;
}

// Order items (pour les vues détail)
export interface OrderItem {
  id:          string;
  productId:   string;
  productName: string;
  quantity:    number;
  unitPrice:   number;
  subtotal:    number;
}

export interface OrderDetail extends Order {
  items: OrderItem[];
}

// Transaction
export interface Transaction {
  id:                string;
  orderId:           string;
  amount:            number;
  method:            PaymentMethod;
  status:            TransactionStatus;
  providerReference: string;
  createdAt:         string;
}

// Notification
export interface Notification {
  id:          string;
  userId:      string;
  title:       string;
  body:        string;
  type:        NotificationType;
  entityType?: string;
  entityId?:   string;
  read:        boolean;
  createdAt:   string;
}

export interface SendNotificationRequest {
  userId?:    string;
  title:      string;
  body:       string;
  type:       NotificationType;
  entityType?: string;
  entityId?:  string;
}

// Audit log
export interface AuditLog {
  id:          string;
  userId?:     string;
  userEmail?:  string;
  action:      string;
  entityType?: string;
  entityId?:   string;
  details?:    string;
  ipAddress?:  string;
  createdAt:   string;
}

// Dashboard
export type ActivityEventType =
  | 'shop_pending'
  | 'order_confirmed'
  | 'user_signup'
  | 'order_cancelled'
  | 'shop_approved';

export interface RecentActivityItem {
  id:    string;
  type:  ActivityEventType;
  label: string;
  sub:   string;
  time:  string;
}

export interface DashboardStats {
  totalUsers:        number;
  totalShops:        number;
  pendingShops:      number;
  totalOrders:       number;
  totalProducts:     number;
  totalRevenue:      number;
  revenueThisMonth:  number;
  ordersThisMonth:   number;
  newUsersThisMonth: number;
  ordersGrowth?:     number;
  revenueGrowth?:    number;
  recentActivity?:   RecentActivityItem[];
  monthlyRevenue: Record<string, number>;
}