'use client'

import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query'
import { useState } from 'react'
import { toast } from 'sonner'
import {
    ShoppingCart, ChevronDown, ChevronUp,
    Clock, CheckCircle, Package, Truck, XCircle, AlertCircle,
} from 'lucide-react'
import { api } from '@/lib/api'
import { formatDate } from '@/lib/utils'
import type { ApiResponse, PageResponse } from '@/types'

// ─── Types ────────────────────────────────────────────────────────────────────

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
    note?:           string
    items:           OrderItem[]
    createdAt:       string
    updatedAt:       string
}

// ─── Config statuts ───────────────────────────────────────────────────────────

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
    PENDING:    'bg-amber-500/10   text-amber-400   border-amber-500/20',
    CONFIRMED:  'bg-sky-500/10     text-sky-400     border-sky-500/20',
    PROCESSING: 'bg-teal-500/10    text-teal-400    border-teal-500/20',
    SHIPPED:    'bg-orange-500/10  text-orange-400  border-orange-500/20',
    DELIVERED:  'bg-emerald-500/10 text-emerald-400 border-emerald-500/20',
    CANCELLED:  'bg-red-500/10     text-red-400     border-red-500/20',
    REFUNDED:   'bg-red-500/10     text-red-400     border-red-500/20',
}

const STATUS_ICON: Record<string, React.ReactNode> = {
    PENDING:    <Clock size={12} />,
    CONFIRMED:  <CheckCircle size={12} />,
    PROCESSING: <Package size={12} />,
    SHIPPED:    <Truck size={12} />,
    DELIVERED:  <CheckCircle size={12} />,
    CANCELLED:  <XCircle size={12} />,
    REFUNDED:   <AlertCircle size={12} />,
}

// Transitions autorisées pour le vendeur
const NEXT_STATUS: Record<string, { value: string; label: string; style: string } | null> = {
    CONFIRMED:  { value: 'PROCESSING', label: '📦 Mettre en préparation', style: 'bg-teal-500/10 text-teal-400 border-teal-500/20 hover:bg-teal-500/20' },
    PROCESSING: { value: 'SHIPPED',    label: '🚚 Marquer comme expédiée', style: 'bg-orange-500/10 text-orange-400 border-orange-500/20 hover:bg-orange-500/20' },
    SHIPPED:    { value: 'DELIVERED',  label: '✅ Marquer comme livrée',   style: 'bg-emerald-500/10 text-emerald-400 border-emerald-500/20 hover:bg-emerald-500/20' },
}

const STATUS_FILTERS = [
    { value: 'ALL',        label: 'Toutes'      },
    { value: 'CONFIRMED',  label: 'Confirmées'  },
    { value: 'PROCESSING', label: 'En prép.'    },
    { value: 'SHIPPED',    label: 'Expédiées'   },
    { value: 'DELIVERED',  label: 'Livrées'     },
    { value: 'CANCELLED',  label: 'Annulées'    },
]

function fmt(amount: number) {
    return new Intl.NumberFormat('fr-FR').format(amount)
}

// ─── Carte commande ───────────────────────────────────────────────────────────

function OrderCard({
    order,
    onUpdateStatus,
    isUpdating,
}: {
    order:          Order
    onUpdateStatus: (orderId: string, status: string) => void
    isUpdating:     boolean
}) {
    const [expanded, setExpanded] = useState(false)
    const style    = STATUS_STYLE[order.status] ?? STATUS_STYLE.PENDING
    const label    = STATUS_LABEL[order.status] ?? order.status
    const icon     = STATUS_ICON[order.status]
    const nextStep = NEXT_STATUS[order.status] ?? null

    return (
        <div className="bg-white/[0.03] border border-white/[0.06] rounded-2xl overflow-hidden">

            {/* Header */}
            <div
                className="flex items-start justify-between p-4 cursor-pointer"
                onClick={() => setExpanded(e => !e)}
            >
                <div className="flex-1 min-w-0">
                    <div className="flex items-center gap-2 flex-wrap">
                        <span className="text-xs font-mono text-slate-300 font-semibold">
                            #{order.id.substring(0, 8).toUpperCase()}
                        </span>
                        <span className={`inline-flex items-center gap-1 px-2 py-0.5
                                          rounded-lg text-[10px] font-medium border ${style}`}>
                            {icon} {label}
                        </span>
                    </div>
                    <p className="text-xs text-slate-500 mt-1">
                        {formatDate(order.createdAt)}
                    </p>
                    <p className="text-xs text-slate-600 mt-0.5 truncate">
                        📍 {order.shippingAddress}
                    </p>
                </div>
                <div className="flex flex-col items-end gap-2 ml-3 shrink-0">
                    <p className="text-sm font-bold text-amber-400 tabular-nums">
                        {fmt(order.totalAmount)} F
                    </p>
                    {expanded
                        ? <ChevronUp size={15} className="text-slate-500" />
                        : <ChevronDown size={15} className="text-slate-500" />
                    }
                </div>
            </div>

            {/* Détail expandable */}
            {expanded && (
                <div className="border-t border-white/[0.06] px-4 py-3 space-y-3">

                    {/* Articles */}
                    <div className="space-y-2">
                        {order.items.map((item, i) => (
                            <div key={i} className="flex items-center justify-between text-xs">
                                <div className="flex items-center gap-2">
                                    <span className="w-5 h-5 rounded bg-amber-500/10
                                                     flex items-center justify-center
                                                     text-amber-400 text-[10px] font-bold shrink-0">
                                        {item.quantity}
                                    </span>
                                    <span className="text-slate-300 truncate max-w-[160px]">
                                        {item.productName}
                                    </span>
                                </div>
                                <span className="text-slate-500 tabular-nums shrink-0 ml-2">
                                    {fmt(item.subtotal)} F
                                </span>
                            </div>
                        ))}
                    </div>

                    {/* Note acheteur */}
                    {order.note && (
                        <div className="bg-white/[0.03] rounded-xl p-3 border border-white/[0.06]">
                            <p className="text-[10px] text-slate-500 mb-1 uppercase tracking-wide">
                                Note de l'acheteur
                            </p>
                            <p className="text-xs text-slate-400">{order.note}</p>
                        </div>
                    )}

                    {/* Total */}
                    <div className="flex items-center justify-between pt-1
                                    border-t border-white/[0.06]">
                        <span className="text-xs text-slate-500">Total</span>
                        <span className="text-sm font-bold text-amber-400 tabular-nums">
                            {fmt(order.totalAmount)} FCFA
                        </span>
                    </div>

                    {/* Action statut */}
                    {nextStep && (
                        <button
                            onClick={() => onUpdateStatus(order.id, nextStep.value)}
                            disabled={isUpdating}
                            className={`w-full py-2.5 rounded-xl text-xs font-medium
                                        border transition-colors disabled:opacity-40
                                        disabled:cursor-not-allowed ${nextStep.style}`}
                        >
                            {isUpdating ? (
                                <span className="flex items-center justify-center gap-2">
                                    <span className="w-3 h-3 border border-current
                                                     border-t-transparent rounded-full animate-spin" />
                                    Mise à jour…
                                </span>
                            ) : nextStep.label}
                        </button>
                    )}
                </div>
            )}
        </div>
    )
}

// ─── Page ─────────────────────────────────────────────────────────────────────

export default function SellerOrdersPage() {
    const queryClient  = useQueryClient()
    const [statusFilter, setStatus] = useState('ALL')
    const [page,         setPage]   = useState(0)

    const { data, isLoading } = useQuery<PageResponse<Order>>({
        queryKey: ['seller-orders', statusFilter, page],
        queryFn:  async () => {
            const params: Record<string, any> = { page, size: 20 }
            if (statusFilter !== 'ALL') params.status = statusFilter
            const { data } = await api.get<ApiResponse<PageResponse<Order>>>(
                '/api/orders/seller', { params })
            return data.data
        },
    })

    const { mutate: updateStatus, isPending: isUpdating } = useMutation({
        mutationFn: ({ orderId, status }: { orderId: string; status: string }) =>
            api.put(`/api/orders/${orderId}/status`, { status }),
        onSuccess: () => {
            queryClient.invalidateQueries({ queryKey: ['seller-orders'] })
            toast.success('Statut mis à jour')
        },
        onError: () => toast.error('Impossible de mettre à jour le statut'),
    })

    const orders = data?.content ?? []

    return (
        <div className="px-4 py-5 space-y-4">

            {/* Header */}
            <div className="flex items-center justify-between">
                <h1 className="text-lg font-bold text-slate-100">Commandes reçues</h1>
                {data && (
                    <span className="text-xs text-slate-500">
                        {data.totalElements} commande{data.totalElements > 1 ? 's' : ''}
                    </span>
                )}
            </div>

            {/* Filtres statut */}
            <div className="flex gap-2 overflow-x-auto pb-1 scrollbar-hide">
                {STATUS_FILTERS.map(f => (
                    <button
                        key={f.value}
                        onClick={() => { setStatus(f.value); setPage(0) }}
                        className={`shrink-0 px-3 py-1.5 rounded-xl text-xs font-medium
                                    border transition-colors ${
                            statusFilter === f.value
                                ? 'bg-amber-500/10 text-amber-400 border-amber-500/30'
                                : 'bg-white/[0.03] text-slate-500 border-white/[0.06] hover:text-slate-300'
                        }`}
                    >
                        {f.label}
                    </button>
                ))}
            </div>

            {/* Liste */}
            {isLoading ? (
                <div className="space-y-3">
                    {[...Array(4)].map((_, i) => (
                        <div key={i} className="h-24 rounded-2xl bg-white/[0.03]
                                                border border-white/[0.06] animate-pulse" />
                    ))}
                </div>
            ) : orders.length === 0 ? (
                <div className="flex flex-col items-center justify-center py-16
                                text-slate-600 bg-white/[0.02] rounded-2xl
                                border border-white/[0.06]">
                    <ShoppingCart size={36} className="mb-3 opacity-30" />
                    <p className="text-sm">Aucune commande</p>
                    {statusFilter !== 'ALL' && (
                        <button
                            onClick={() => setStatus('ALL')}
                            className="mt-2 text-xs text-amber-400 hover:text-amber-300 transition-colors"
                        >
                            Voir toutes les commandes
                        </button>
                    )}
                </div>
            ) : (
                <div className="space-y-3">
                    {orders.map(order => (
                        <OrderCard
                            key={order.id}
                            order={order}
                            onUpdateStatus={(id, status) =>
                                updateStatus({ orderId: id, status })}
                            isUpdating={isUpdating}
                        />
                    ))}
                </div>
            )}

            {/* Pagination */}
            {data && data.totalPages > 1 && (
                <div className="flex items-center justify-between pt-2">
                    <button
                        onClick={() => setPage(p => p - 1)}
                        disabled={data.first}
                        className="px-4 py-2 text-xs rounded-xl border border-white/[0.08]
                                   text-slate-400 hover:bg-white/[0.04] disabled:opacity-30
                                   disabled:cursor-not-allowed transition-colors"
                    >
                        Précédent
                    </button>
                    <span className="text-xs text-slate-500 tabular-nums">
                        {page + 1} / {data.totalPages}
                    </span>
                    <button
                        onClick={() => setPage(p => p + 1)}
                        disabled={data.last}
                        className="px-4 py-2 text-xs rounded-xl border border-white/[0.08]
                                   text-slate-400 hover:bg-white/[0.04] disabled:opacity-30
                                   disabled:cursor-not-allowed transition-colors"
                    >
                        Suivant
                    </button>
                </div>
            )}
        </div>
    )
}