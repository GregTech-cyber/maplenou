// app/(seller)/seller/products/page.tsx
'use client'

import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query'
import { useState } from 'react'
import { toast } from 'sonner'
import { Package, Search, ImageOff, CheckCircle, XCircle, Clock, AlertTriangle } from 'lucide-react'
import { api } from '@/lib/api'
import type { ApiResponse, PageResponse } from '@/types'

// ─── Types ────────────────────────────────────────────────────────────────────

interface Product {
    id:              string
    name:            string
    description:     string
    price:           number
    discountPrice?:  number
    effectivePrice:  number
    stockQuantity:   number
    status:          string
    shopName:        string
    categoryName:    string
    primaryImageUrl?: string
    createdAt:       string
}

// ─── Helpers ──────────────────────────────────────────────────────────────────

const STATUS_LABEL: Record<string, string> = {
    DRAFT:        'Brouillon',
    PENDING:      'En attente',
    APPROVED:     'Approuvé',
    REJECTED:     'Rejeté',
    OUT_OF_STOCK: 'Rupture',
}

const STATUS_STYLE: Record<string, string> = {
    DRAFT:        'bg-white/[0.04]   text-slate-400  border-white/[0.08]',
    PENDING:      'bg-amber-500/10   text-amber-400  border-amber-500/20',
    APPROVED:     'bg-emerald-500/10 text-emerald-400 border-emerald-500/20',
    REJECTED:     'bg-red-500/10     text-red-400    border-red-500/20',
    OUT_OF_STOCK: 'bg-orange-500/10  text-orange-400 border-orange-500/20',
}

const STATUS_ICON: Record<string, React.ReactNode> = {
    DRAFT:        <Clock size={11} />,
    PENDING:      <Clock size={11} />,
    APPROVED:     <CheckCircle size={11} />,
    REJECTED:     <XCircle size={11} />,
    OUT_OF_STOCK: <AlertTriangle size={11} />,
}

function fmt(amount: number) {
    return new Intl.NumberFormat('fr-FR').format(amount)
}

// ─── Carte produit ────────────────────────────────────────────────────────────

function ProductCard({
    product,
    onDelete,
    isDeleting,
}: {
    product:   Product
    onDelete:  (id: string) => void
    isDeleting: boolean
}) {
    const [confirmDelete, setConfirmDelete] = useState(false)
    const style = STATUS_STYLE[product.status] ?? STATUS_STYLE.DRAFT
    const label = STATUS_LABEL[product.status] ?? product.status
    const icon  = STATUS_ICON[product.status]

    return (
        <div className="bg-white/[0.03] border border-white/[0.06] rounded-2xl overflow-hidden">
            <div className="flex gap-3 p-3">

                {/* Image */}
                <div className="w-20 h-20 rounded-xl bg-white/[0.04] border border-white/[0.06]
                                flex items-center justify-center shrink-0 overflow-hidden">
                    {product.primaryImageUrl ? (
                        <img src={product.primaryImageUrl} alt={product.name}
                            className="w-full h-full object-cover" />
                    ) : (
                        <ImageOff size={20} className="text-slate-600" />
                    )}
                </div>

                {/* Infos */}
                <div className="flex-1 min-w-0">
                    <div className="flex items-start justify-between gap-2">
                        <p className="text-sm font-medium text-slate-200 leading-snug
                                      line-clamp-2 flex-1">
                            {product.name}
                        </p>
                        <span className={`inline-flex items-center gap-1 shrink-0 px-2 py-0.5
                                          rounded-lg text-[10px] font-medium border ${style}`}>
                            {icon} {label}
                        </span>
                    </div>

                    <p className="text-xs text-slate-500 mt-0.5">{product.categoryName}</p>

                    <div className="flex items-center justify-between mt-2">
                        <div>
                            <span className="text-sm font-bold text-amber-400 tabular-nums">
                                {fmt(product.effectivePrice)} F
                            </span>
                            {product.discountPrice && (
                                <span className="text-xs text-slate-600 line-through ml-1.5 tabular-nums">
                                    {fmt(product.price)} F
                                </span>
                            )}
                        </div>
                        <span className={`text-xs tabular-nums ${
                            product.stockQuantity === 0
                                ? 'text-red-400'
                                : product.stockQuantity <= 5
                                    ? 'text-orange-400'
                                    : 'text-slate-500'
                        }`}>
                            {product.stockQuantity} en stock
                        </span>
                    </div>
                </div>
            </div>

            {/* Actions */}
            {product.status !== 'REJECTED' && (
                <div className="flex border-t border-white/[0.06]">
                    {!confirmDelete ? (
                        <button
                            onClick={() => setConfirmDelete(true)}
                            className="flex-1 py-2.5 text-xs text-red-400 hover:bg-red-500/10
                                       transition-colors flex items-center justify-center gap-1.5"
                        >
                            <XCircle size={13} /> Supprimer
                        </button>
                    ) : (
                        <>
                            <button
                                onClick={() => setConfirmDelete(false)}
                                className="flex-1 py-2.5 text-xs text-slate-400
                                           hover:bg-white/[0.04] transition-colors border-r border-white/[0.06]"
                            >
                                Annuler
                            </button>
                            <button
                                onClick={() => onDelete(product.id)}
                                disabled={isDeleting}
                                className="flex-1 py-2.5 text-xs text-red-400 font-medium
                                           hover:bg-red-500/10 disabled:opacity-40 transition-colors"
                            >
                                {isDeleting ? 'Suppression…' : 'Confirmer'}
                            </button>
                        </>
                    )}
                </div>
            )}
        </div>
    )
}

// ─── Page ─────────────────────────────────────────────────────────────────────

const STATUS_FILTERS = [
    { value: 'ALL',      label: 'Tous'      },
    { value: 'APPROVED', label: 'Approuvés' },
    { value: 'PENDING',  label: 'En attente'},
    { value: 'REJECTED', label: 'Rejetés'   },
    { value: 'DRAFT',    label: 'Brouillons'},
]

export default function SellerProductsPage() {
    const queryClient = useQueryClient()
    const [search,    setSearch]    = useState('')
    const [statusFilter, setStatus] = useState('ALL')
    const [page,      setPage]      = useState(0)

    const { data, isLoading } = useQuery<PageResponse<Product>>({
        queryKey: ['seller-products', statusFilter, page, search],
        queryFn:  async () => {
            const params: Record<string, any> = { page, size: 20 }
            if (statusFilter !== 'ALL') params.status = statusFilter
            if (search)                 params.search  = search
            const { data } = await api.get<ApiResponse<PageResponse<Product>>>(
                '/api/products/me', { params })
            return data.data
        },
    })

    const { mutate: deleteProduct, isPending: isDeleting } = useMutation({
        mutationFn: (id: string) => api.delete(`/api/products/${id}`),
        onSuccess:  () => {
            queryClient.invalidateQueries({ queryKey: ['seller-products'] })
            toast.success('Produit supprimé')
        },
        onError: () => toast.error('Impossible de supprimer le produit'),
    })

    const products = data?.content ?? []

    return (
        <div className="px-4 py-5 space-y-4">

            {/* Header */}
            <div className="flex items-center justify-between">
                <h1 className="text-lg font-bold text-slate-100">Mes produits</h1>
                {data && (
                    <span className="text-xs text-slate-500">
                        {data.totalElements} produit{data.totalElements > 1 ? 's' : ''}
                    </span>
                )}
            </div>

            {/* Recherche */}
            <div className="relative">
                <Search size={14} className="absolute left-3 top-1/2 -translate-y-1/2 text-slate-500" />
                <input
                    value={search}
                    onChange={e => { setSearch(e.target.value); setPage(0) }}
                    placeholder="Rechercher un produit…"
                    className="w-full pl-9 pr-4 py-2.5 bg-white/[0.04] border border-white/[0.08]
                               rounded-xl text-sm text-slate-200 placeholder-slate-600
                               focus:outline-none focus:border-amber-500/50 transition-colors"
                />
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
                        <div key={i} className="h-28 rounded-2xl bg-white/[0.03]
                                                border border-white/[0.06] animate-pulse" />
                    ))}
                </div>
            ) : products.length === 0 ? (
                <div className="flex flex-col items-center justify-center py-16
                                text-slate-600 bg-white/[0.02] rounded-2xl
                                border border-white/[0.06]">
                    <Package size={36} className="mb-3 opacity-30" />
                    <p className="text-sm">Aucun produit trouvé</p>
                    <p className="text-xs mt-1 text-slate-700">
                        Ajoutez des produits depuis l'app mobile
                    </p>
                </div>
            ) : (
                <div className="space-y-3">
                    {products.map(p => (
                        <ProductCard
                            key={p.id}
                            product={p}
                            onDelete={deleteProduct}
                            isDeleting={isDeleting}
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