// app/(seller)/seller/profile/page.tsx
'use client'

import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query'
import { useState } from 'react'
import { toast } from 'sonner'
import { useAuthStore } from '@/store/authStore'
import { useLogout } from '@/hooks/useAuth'
import { api } from '@/lib/api'
import { formatDate } from '@/lib/utils'
import {
    Store, User, Mail, Calendar,
    Pencil, Check, X, LogOut, ChevronRight,
} from 'lucide-react'
import type { ApiResponse } from '@/types'

// ─── Types ────────────────────────────────────────────────────────────────────

interface Shop {
    id:          string
    name:        string
    description: string
    logoUrl?:    string
    bannerUrl?:  string
    status:      string
    createdAt:   string
}

const SHOP_STATUS_LABEL: Record<string, string> = {
    PENDING:   'En attente d\'approbation',
    APPROVED:  'Active',
    SUSPENDED: 'Suspendue',
    REJECTED:  'Rejetée',
}

const SHOP_STATUS_STYLE: Record<string, string> = {
    PENDING:   'bg-amber-500/10   text-amber-400   border-amber-500/20',
    APPROVED:  'bg-emerald-500/10 text-emerald-400 border-emerald-500/20',
    SUSPENDED: 'bg-white/[0.04]   text-slate-400   border-white/[0.08]',
    REJECTED:  'bg-red-500/10     text-red-400     border-red-500/20',
}

// ─── Composants ───────────────────────────────────────────────────────────────

function InfoRow({ icon, label, value }: {
    icon:  React.ReactNode
    label: string
    value: string
}) {
    return (
        <div className="flex items-center gap-3 py-3 border-b border-white/[0.06] last:border-0">
            <div className="w-8 h-8 rounded-xl bg-white/[0.04] border border-white/[0.06]
                            flex items-center justify-center text-slate-500 shrink-0">
                {icon}
            </div>
            <div className="flex-1 min-w-0">
                <p className="text-[10px] text-slate-600 uppercase tracking-wide">{label}</p>
                <p className="text-sm text-slate-200 truncate mt-0.5">{value}</p>
            </div>
        </div>
    )
}

// ─── Page ─────────────────────────────────────────────────────────────────────

export default function SellerProfilePage() {
    const { user }     = useAuthStore()
    const logout       = useLogout()
    const queryClient  = useQueryClient()

    // ── Edition boutique ───────────────────────────────────────────
    const [editing,  setEditing]  = useState(false)
    const [shopName, setShopName] = useState('')
    const [shopDesc, setShopDesc] = useState('')

    // ── Fetch boutique ─────────────────────────────────────────────
    const { data: shop, isLoading } = useQuery<Shop>({
        queryKey: ['seller-shop-profile'],
        queryFn:  async () => {
            const { data } = await api.get<ApiResponse<Shop>>('/api/shops/my')
            return data.data
        },
        staleTime: 30_000,
    })

    function startEdit() {
        setShopName(shop?.name        ?? '')
        setShopDesc(shop?.description ?? '')
        setEditing(true)
    }

    // ── Mise à jour boutique ───────────────────────────────────────
    const { mutate: updateShop, isPending: isSaving } = useMutation({
        mutationFn: () => api.put('/api/shops/my', {
            name:        shopName.trim(),
            description: shopDesc.trim(),
        }),
        onSuccess: () => {
            queryClient.invalidateQueries({ queryKey: ['seller-shop-profile'] })
            queryClient.invalidateQueries({ queryKey: ['seller-shop'] })
            toast.success('Boutique mise à jour')
            setEditing(false)
        },
        onError: () => toast.error('Impossible de mettre à jour la boutique'),
    })

    return (
        <div className="px-4 py-5 space-y-5">

            <h1 className="text-lg font-bold text-slate-100">Mon profil</h1>

            {/* ── Infos compte ────────────────────────────────── */}
            <section>
                <p className="text-xs text-slate-500 uppercase tracking-wide mb-3">
                    Compte
                </p>
                <div className="bg-white/[0.03] border border-white/[0.06] rounded-2xl px-4">

                    {/* Avatar */}
                    <div className="flex items-center gap-4 py-4 border-b border-white/[0.06]">
                        <div className="w-14 h-14 rounded-2xl bg-amber-500/15 border border-amber-500/20
                                        flex items-center justify-center shrink-0">
                            <span className="text-amber-400 text-xl font-bold">
                                {user?.name?.charAt(0).toUpperCase() ?? 'V'}
                            </span>
                        </div>
                        <div>
                            <p className="text-base font-semibold text-slate-100">
                                {user?.name ?? '—'}
                            </p>
                            <span className="inline-flex px-2 py-0.5 rounded-lg text-[10px]
                                             font-medium bg-teal-500/10 text-teal-400
                                             border border-teal-500/20 mt-1">
                                Vendeur
                            </span>
                        </div>
                    </div>

                    <InfoRow
                        icon={<Mail size={14} />}
                        label="Email"
                        value={user?.email ?? '—'}
                    />
                </div>
            </section>

            {/* ── Boutique ─────────────────────────────────────── */}
            <section>
                <div className="flex items-center justify-between mb-3">
                    <p className="text-xs text-slate-500 uppercase tracking-wide">Boutique</p>
                    {!editing && shop && (
                        <button
                            onClick={startEdit}
                            className="flex items-center gap-1 text-xs text-amber-400
                                       hover:text-amber-300 transition-colors"
                        >
                            <Pencil size={12} /> Modifier
                        </button>
                    )}
                </div>

                {isLoading ? (
                    <div className="h-40 rounded-2xl bg-white/[0.03] border border-white/[0.06]
                                    animate-pulse" />
                ) : shop ? (
                    <div className="bg-white/[0.03] border border-white/[0.06] rounded-2xl overflow-hidden">

                        {/* Banner / Logo */}
                        {shop.bannerUrl && (
                            <div className="h-20 overflow-hidden">
                                <img src={shop.bannerUrl} alt=""
                                    className="w-full h-full object-cover opacity-60" />
                            </div>
                        )}

                        <div className="px-4 pb-4">
                            {/* Logo + statut */}
                            <div className="flex items-end justify-between -mt-2 mb-3">
                                <div className="w-12 h-12 rounded-xl bg-white/[0.06]
                                                border-2 border-[#0d1117]
                                                flex items-center justify-center overflow-hidden">
                                    {shop.logoUrl
                                        ? <img src={shop.logoUrl} alt=""
                                               className="w-full h-full object-cover" />
                                        : <Store size={20} className="text-slate-500" />
                                    }
                                </div>
                                <span className={`inline-flex px-2.5 py-1 rounded-xl text-[10px]
                                                  font-medium border
                                                  ${SHOP_STATUS_STYLE[shop.status] ?? SHOP_STATUS_STYLE.PENDING}`}>
                                    {SHOP_STATUS_LABEL[shop.status] ?? shop.status}
                                </span>
                            </div>

                            {editing ? (
                                /* Formulaire édition */
                                <div className="space-y-3">
                                    <div>
                                        <label className="block text-[10px] text-slate-500
                                                          uppercase tracking-wide mb-1">
                                            Nom de la boutique
                                        </label>
                                        <input
                                            value={shopName}
                                            onChange={e => setShopName(e.target.value)}
                                            maxLength={100}
                                            className="w-full px-3 py-2 bg-white/[0.04]
                                                       border border-white/[0.08] rounded-xl
                                                       text-sm text-slate-200
                                                       focus:outline-none focus:border-amber-500/50
                                                       transition-colors"
                                        />
                                    </div>
                                    <div>
                                        <label className="block text-[10px] text-slate-500
                                                          uppercase tracking-wide mb-1">
                                            Description
                                        </label>
                                        <textarea
                                            value={shopDesc}
                                            onChange={e => setShopDesc(e.target.value)}
                                            maxLength={500}
                                            rows={3}
                                            className="w-full px-3 py-2 bg-white/[0.04]
                                                       border border-white/[0.08] rounded-xl
                                                       text-sm text-slate-200 resize-none
                                                       focus:outline-none focus:border-amber-500/50
                                                       transition-colors"
                                        />
                                        <p className="text-right text-[10px] text-slate-600 mt-1">
                                            {shopDesc.length}/500
                                        </p>
                                    </div>
                                    <div className="flex gap-2">
                                        <button
                                            onClick={() => setEditing(false)}
                                            disabled={isSaving}
                                            className="flex-1 flex items-center justify-center gap-1.5
                                                       py-2.5 rounded-xl text-xs border border-white/[0.08]
                                                       text-slate-400 hover:bg-white/[0.04]
                                                       disabled:opacity-40 transition-colors"
                                        >
                                            <X size={13} /> Annuler
                                        </button>
                                        <button
                                            onClick={() => updateShop()}
                                            disabled={isSaving || !shopName.trim()}
                                            className="flex-1 flex items-center justify-center gap-1.5
                                                       py-2.5 rounded-xl text-xs font-medium
                                                       bg-amber-500 text-black hover:bg-amber-400
                                                       disabled:opacity-40 disabled:cursor-not-allowed
                                                       transition-colors"
                                        >
                                            {isSaving
                                                ? <span className="w-3 h-3 border border-black
                                                                   border-t-transparent rounded-full
                                                                   animate-spin" />
                                                : <Check size={13} />
                                            }
                                            Enregistrer
                                        </button>
                                    </div>
                                </div>
                            ) : (
                                /* Affichage */
                                <div className="space-y-1">
                                    <p className="text-sm font-semibold text-slate-100">
                                        {shop.name}
                                    </p>
                                    <p className="text-xs text-slate-500 leading-relaxed">
                                        {shop.description || 'Aucune description'}
                                    </p>
                                    <p className="text-[10px] text-slate-600 pt-1">
                                        Membre depuis {formatDate(shop.createdAt)}
                                    </p>
                                </div>
                            )}
                        </div>
                    </div>
                ) : (
                    <div className="flex flex-col items-center justify-center py-10
                                    bg-white/[0.02] rounded-2xl border border-white/[0.06]
                                    text-slate-600">
                        <Store size={32} className="mb-2 opacity-30" />
                        <p className="text-sm">Aucune boutique configurée</p>
                    </div>
                )}
            </section>

            {/* ── Déconnexion ──────────────────────────────────── */}
            <section>
                <button
                    onClick={logout}
                    className="w-full flex items-center justify-between px-4 py-3.5
                               bg-white/[0.03] border border-white/[0.06] rounded-2xl
                               text-sm text-red-400 hover:bg-red-500/10
                               transition-colors group"
                >
                    <div className="flex items-center gap-3">
                        <div className="w-8 h-8 rounded-xl bg-red-500/10 border border-red-500/20
                                        flex items-center justify-center">
                            <LogOut size={14} className="text-red-400" />
                        </div>
                        Se déconnecter
                    </div>
                    <ChevronRight size={15} className="text-slate-600 group-hover:text-red-400
                                                       transition-colors" />
                </button>
            </section>
        </div>
    )
}