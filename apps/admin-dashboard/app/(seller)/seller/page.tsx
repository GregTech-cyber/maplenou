// app/(seller)/seller/page.tsx
'use client'

import { useQuery } from '@tanstack/react-query'
import { useAuthStore } from '@/store/authStore'
import { api } from '@/lib/api'
import { formatDate } from '@/lib/utils'
import {
    ShoppingCart, Package, TrendingUp,
    Clock, CheckCircle, Truck, AlertCircle,
} from 'lucide-react'
import type { ApiResponse, PageResponse } from '@/types'

// ─── Types locaux ─────────────────────────────────────────────────────────────

interface SellerShop {
    id:          string
    name:        string
    status:      string
    logoUrl?:    string
}

interface OrderItem {
    productName: string
    quantity:    number
    unitPrice:   number
    subtotal:    number
}

interface Order {
    id:              string
    status:          string
    totalAmount:     number
    shippingAddress: string
    items:           OrderItem[]
    createdAt:       string
}

// ─── Helpers ──────────────────────────────────────────────────────────────────

const STATUS_LABEL: Record<string, string> = {
    PENDING:    'En attente',
    CONFIRMED:  'Confirmée',
    PROCESSING: 'En préparation',
    SHIPPED:    'Expédiée',
    DELIVERED:  'Livrée',
    CANCELLED:  'Annulée',
    REFUNDED:   'Remboursée',
}

const STATUS_STYLE: Record<string, string> = {
    PENDING:    'bg-amber-500/10  text-amber-400  border-amber-500/20',
    CONFIRMED:  'bg-sky-500/10    text-sky-400    border-sky-500/20',
    PROCESSING: 'bg-teal-500/10   text-teal-400   border-teal-500/20',
    SHIPPED:    'bg-orange-500/10 text-orange-400 border-orange-500/20',
    DELIVERED:  'bg-emerald-500/10 text-emerald-400 border-emerald-500/20',
    CANCELLED:  'bg-red-500/10    text-red-400    border-red-500/20',
    REFUNDED:   'bg-red-500/10    text-red-400    border-red-500/20',
}

const STATUS_ICON: Record<string, React.ReactNode> = {
    PENDING:    <Clock    size={13} />,
    CONFIRMED:  <CheckCircle size={13} />,
    PROCESSING: <Package  size={13} />,
    SHIPPED:    <Truck    size={13} />,
    DELIVERED:  <CheckCircle size={13} />,
    CANCELLED:  <AlertCircle size={13} />,
}

function fmt(amount: number) {
    return new Intl.NumberFormat('fr-FR').format(amount) + ' FCFA'
}

// ─── Composants ───────────────────────────────────────────────────────────────

function KpiCard({ label, value, sub, icon }: {
    label: string
    value: string
    sub?:  string
    icon:  React.ReactNode
}) {
    return (
        <div className="bg-white/[0.03] border border-white/[0.06] rounded-2xl p-4">
            <div className="flex items-start justify-between mb-3">
                <p className="text-xs text-slate-500">{label}</p>
                <div className="w-8 h-8 rounded-xl bg-amber-500/10 border border-amber-500/20
                                flex items-center justify-center text-amber-400">
                    {icon}
                </div>
            </div>
            <p className="text-xl font-bold text-slate-100 tabular-nums">{value}</p>
            {sub && <p className="text-xs text-slate-600 mt-1">{sub}</p>}
        </div>
    )
}

function OrderCard({ order }: { order: Order }) {
    const style = STATUS_STYLE[order.status] ?? STATUS_STYLE.PENDING
    const label = STATUS_LABEL[order.status] ?? order.status
    const icon  = STATUS_ICON[order.status]

    return (
        <div className="bg-white/[0.03] border border-white/[0.06] rounded-2xl p-4 space-y-3">
            <div className="flex items-start justify-between gap-3">
                <div>
                    <p className="text-xs font-mono text-slate-400">
                        #{order.id.substring(0, 8).toUpperCase()}
                    </p>
                    <p className="text-xs text-slate-600 mt-0.5">
                        {formatDate(order.createdAt)}
                    </p>
                </div>
                <span className={`inline-flex items-center gap-1 px-2.5 py-1 rounded-lg
                                  text-xs font-medium border ${style}`}>
                    {icon} {label}
                </span>
            </div>

            {/* Articles */}
            <div className="space-y-1.5">
                {order.items.map((item, i) => (
                    <div key={i} className="flex items-center justify-between text-xs">
                        <span className="text-slate-400 truncate max-w-[180px]">
                            ×{item.quantity} {item.productName}
                        </span>
                        <span className="text-slate-500 shrink-0 ml-2">
                            {fmt(item.subtotal)}
                        </span>
                    </div>
                ))}
            </div>

            <div className="flex items-center justify-between pt-2 border-t border-white/[0.06]">
                <p className="text-xs text-slate-500 truncate max-w-[160px]">
                    📍 {order.shippingAddress}
                </p>
                <p className="text-sm font-bold text-amber-400 tabular-nums shrink-0">
                    {fmt(order.totalAmount)}
                </p>
            </div>
        </div>
    )
}

// ─── Page ─────────────────────────────────────────────────────────────────────

export default function SellerDashboardPage() {
    const { user } = useAuthStore()

    // Boutique
    const { data: shop } = useQuery<SellerShop>({
        queryKey: ['seller-shop'],
        queryFn:  async () => {
            const { data } = await api.get<ApiResponse<SellerShop>>('/api/shops/my')
            return data.data
        },
    })

    // Commandes (toutes, pour les stats + les récentes)
    const { data: ordersPage, isLoading } = useQuery<PageResponse<Order>>({
        queryKey: ['seller-orders-dashboard'],
        queryFn:  async () => {
            const { data } = await api.get<ApiResponse<PageResponse<Order>>>(
                '/api/orders/seller', { params: { page: 0, size: 50 } }
            )
            return data.data
        },
    })

    const orders = ordersPage?.content ?? []

    // ── Calculs stats ──────────────────────────────────────────────
    const totalOrders    = ordersPage?.totalElements ?? 0
    const pendingOrders  = orders.filter(o => o.status === 'CONFIRMED' || o.status === 'PROCESSING').length
    const revenue        = orders
        .filter(o => o.status === 'DELIVERED')
        .reduce((sum, o) => sum + o.totalAmount, 0)
    const recentOrders   = orders.slice(0, 5)

    return (
        <div className="px-4 py-5 space-y-6">

            {/* Greeting */}
            <div>
                <h1 className="text-lg font-bold text-slate-100">
                    Bonjour, {user?.name?.split(' ')[0] ?? 'Vendeur'} 👋
                </h1>
                {shop && (
                    <p className="text-xs text-slate-500 mt-0.5">
                        {shop.name} ·{' '}
                        <span className={shop.status === 'APPROVED'
                            ? 'text-emerald-400' : 'text-amber-400'}>
                            {shop.status === 'APPROVED' ? 'Active' : 'En attente'}
                        </span>
                    </p>
                )}
            </div>

            {/* KPIs */}
            {isLoading ? (
                <div className="grid grid-cols-2 gap-3">
                    {[...Array(4)].map((_, i) => (
                        <div key={i} className="h-24 rounded-2xl bg-white/[0.03]
                                                border border-white/[0.06] animate-pulse" />
                    ))}
                </div>
            ) : (
                <div className="grid grid-cols-2 gap-3">
                    <KpiCard
                        label="Commandes totales"
                        value={String(totalOrders)}
                        icon={<ShoppingCart size={15} />}
                    />
                    <KpiCard
                        label="À traiter"
                        value={String(pendingOrders)}
                        sub="confirmées ou en préparation"
                        icon={<Clock size={15} />}
                    />
                    <KpiCard
                        label="Revenus livrés"
                        value={fmt(revenue)}
                        icon={<TrendingUp size={15} />}
                    />
                    <KpiCard
                        label="Produits actifs"
                        value="—"
                        sub="voir onglet Produits"
                        icon={<Package size={15} />}
                    />
                </div>
            )}

            {/* Commandes récentes */}
            <div>
                <div className="flex items-center justify-between mb-3">
                    <h2 className="text-sm font-semibold text-slate-200">
                        Commandes récentes
                    </h2>
                    <a href="/seller/orders"
                        className="text-xs text-amber-400 hover:text-amber-300 transition-colors">
                        Voir tout
                    </a>
                </div>

                {isLoading ? (
                    <div className="space-y-3">
                        {[...Array(3)].map((_, i) => (
                            <div key={i} className="h-28 rounded-2xl bg-white/[0.03]
                                                    border border-white/[0.06] animate-pulse" />
                        ))}
                    </div>
                ) : recentOrders.length === 0 ? (
                    <div className="flex flex-col items-center justify-center py-12
                                    text-slate-600 bg-white/[0.02] rounded-2xl
                                    border border-white/[0.06]">
                        <ShoppingCart size={32} className="mb-2 opacity-30" />
                        <p className="text-sm">Aucune commande pour l'instant</p>
                    </div>
                ) : (
                    <div className="space-y-3">
                        {recentOrders.map(order => (
                            <OrderCard key={order.id} order={order} />
                        ))}
                    </div>
                )}
            </div>
        </div>
    )
}