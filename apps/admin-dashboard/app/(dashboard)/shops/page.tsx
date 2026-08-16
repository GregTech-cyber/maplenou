'use client'

import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query'
import { useState } from 'react'
import { toast } from 'sonner'
import { CheckCircle, XCircle, Store, Search } from 'lucide-react'
import { api } from '@/lib/api'
import { formatDate } from '@/lib/utils'
import type { ApiResponse, PageResponse, Shop, ShopStatus } from '@/types'

const STATUS_LABELS: Record<ShopStatus, string> = {
  PENDING: 'En attente', APPROVED: 'Approuvée', SUSPENDED: 'Suspendue', REJECTED: 'Rejetée',
}

const STATUS_STYLES: Record<ShopStatus, string> = {
  PENDING:   'bg-amber-500/10  text-amber-500  border border-amber-500/20',
  APPROVED:  'bg-emerald-500/10 text-emerald-500 border border-emerald-500/20',
  SUSPENDED: 'bg-slate-500/10  text-slate-400  border border-slate-500/20',
  REJECTED:  'bg-red-500/10    text-red-400    border border-red-500/20',
}

const TOAST_MESSAGES: Record<ShopStatus, string> = {
  PENDING: 'Boutique remise en attente', APPROVED: 'Boutique approuvée',
  SUSPENDED: 'Boutique suspendue', REJECTED: 'Boutique rejetée',
}

const inputStyle: React.CSSProperties = {
  background: 'var(--bg-hover)', border: '1px solid var(--border)', color: 'var(--text-primary)',
}

export default function ShopsPage() {
  const queryClient = useQueryClient()
  const [search, setSearch] = useState('')
  const [status, setStatus] = useState<ShopStatus | 'ALL'>('ALL')
  const [page, setPage]     = useState(0)

  const { data, isLoading } = useQuery({
    queryKey: ['shops', status, page, search],
    queryFn: async () => {
      const params: Record<string, any> = { page, size: 10 }
      if (status !== 'ALL') params.status = status
      if (search) params.search = search
      const { data } = await api.get<ApiResponse<PageResponse<Shop>>>('/api/shops/admin/all', { params })
      return data.data
    },
  })

  const { mutate: updateStatus } = useMutation({
    mutationFn: async ({ shopId, newStatus }: { shopId: string; newStatus: ShopStatus }) => {
      await api.patch(`/api/shops/admin/${shopId}/status`, { status: newStatus })
    },
    onSuccess: (_, { newStatus }) => {
      queryClient.invalidateQueries({ queryKey: ['shops'] })
      toast.success(TOAST_MESSAGES[newStatus])
    },
    onError: () => toast.error('Impossible de modifier le statut'),
  })

  return (
    <div className="max-w-5xl space-y-5">

      {/* Filtres */}
      <div className="flex flex-col sm:flex-row gap-3">
        <div className="relative flex-1">
          <Search size={14} className="absolute left-3 top-1/2 -translate-y-1/2" style={{ color: 'var(--text-muted)' }} />
          <input value={search} onChange={e => { setSearch(e.target.value); setPage(0) }}
            placeholder="Rechercher une boutique…"
            className="w-full pl-9 pr-4 py-2 rounded-xl text-sm focus:outline-none transition-colors"
            style={inputStyle} />
        </div>
        <select value={status} onChange={e => { setStatus(e.target.value as ShopStatus | 'ALL'); setPage(0) }}
          className="px-3 py-2 rounded-xl text-sm focus:outline-none transition-colors" style={inputStyle}>
          <option value="ALL">Tous les statuts</option>
          <option value="PENDING">En attente</option>
          <option value="APPROVED">Approuvées</option>
          <option value="SUSPENDED">Suspendues</option>
          <option value="REJECTED">Rejetées</option>
        </select>
      </div>

      {/* Tableau */}
      <div className="border rounded-2xl overflow-hidden" style={{ borderColor: 'var(--border)' }}>
        {isLoading ? (
          <div className="flex items-center justify-center h-48">
            <div className="w-6 h-6 border-2 border-amber-500 border-t-transparent rounded-full animate-spin" />
          </div>
        ) : !data?.content.length ? (
          <div className="flex flex-col items-center justify-center h-48" style={{ color: 'var(--text-muted)' }}>
            <Store size={32} className="mb-2 opacity-30" />
            <p className="text-sm">Aucune boutique trouvée</p>
          </div>
        ) : (
          <table className="w-full text-sm">
            <thead>
              <tr className="border-b" style={{ borderColor: 'var(--border)', background: 'var(--bg-hover)' }}>
                {['Boutique', 'Vendeur', 'Créée le', 'Statut', 'Actions'].map((h, i) => (
                  <th key={h} className={`${i === 4 ? 'text-right px-5' : 'text-left px-4'} py-3 text-xs font-medium uppercase tracking-wide`}
                      style={{ color: 'var(--text-muted)' }}>{h}</th>
                ))}
              </tr>
            </thead>
            <tbody>
              {data.content.map(shop => (
                <tr key={shop.id} className="border-b transition-colors" style={{ borderColor: 'var(--border)' }}
                    onMouseEnter={e => (e.currentTarget.style.background = 'var(--bg-hover)')}
                    onMouseLeave={e => (e.currentTarget.style.background = 'transparent')}>

                  <td className="px-5 py-4">
                    <div className="flex items-center gap-3">
                      <div className="w-8 h-8 rounded-lg bg-amber-500/10 border border-amber-500/20 flex items-center justify-center shrink-0">
                        {shop.logoUrl
                          ? <img src={shop.logoUrl} alt="" className="w-full h-full object-cover rounded-lg" />
                          : <Store size={14} className="text-amber-500" />}
                      </div>
                      <div>
                        <p className="font-medium" style={{ color: 'var(--text-primary)' }}>{shop.name}</p>
                        <p className="text-xs truncate max-w-[200px]" style={{ color: 'var(--text-muted)' }}>{shop.description}</p>
                      </div>
                    </div>
                  </td>

                  <td className="px-4 py-4">
                    <p style={{ color: 'var(--text-secondary)' }}>{shop.sellerName}</p>
                    <p className="text-xs" style={{ color: 'var(--text-muted)' }}>Email du boutiquier</p>
                  </td>

                  <td className="px-4 py-4 text-xs" style={{ color: 'var(--text-secondary)' }}>
                    {formatDate(shop.createdAt)}
                  </td>

                  <td className="px-4 py-4">
                    <span className={`inline-flex px-2.5 py-1 rounded-lg text-xs font-medium ${STATUS_STYLES[shop.status]}`}>
                      {STATUS_LABELS[shop.status]}
                    </span>
                  </td>

                  <td className="px-5 py-4">
                    <div className="flex items-center justify-end gap-2">
                      {shop.status === 'PENDING' && (<>
                        <button onClick={() => updateStatus({ shopId: shop.id, newStatus: 'APPROVED' })}
                          className="flex items-center gap-1.5 px-3 py-1.5 rounded-lg text-xs font-medium
                                     bg-emerald-500/10 text-emerald-500 border border-emerald-500/20 hover:bg-emerald-500/20 transition-colors">
                          <CheckCircle size={12} /> Approuver
                        </button>
                        <button onClick={() => updateStatus({ shopId: shop.id, newStatus: 'REJECTED' })}
                          className="flex items-center gap-1.5 px-3 py-1.5 rounded-lg text-xs font-medium
                                     bg-red-500/10 text-red-400 border border-red-500/20 hover:bg-red-500/20 transition-colors">
                          <XCircle size={12} /> Rejeter
                        </button>
                      </>)}
                      {shop.status === 'APPROVED' && (
                        <button onClick={() => updateStatus({ shopId: shop.id, newStatus: 'SUSPENDED' })}
                          className="flex items-center gap-1.5 px-3 py-1.5 rounded-lg text-xs font-medium
                                     bg-orange-500/10 text-orange-400 border border-orange-500/20 hover:bg-orange-500/20 transition-colors">
                          <XCircle size={12} /> Suspendre
                        </button>
                      )}
                      {shop.status === 'SUSPENDED' && (
                        <button onClick={() => updateStatus({ shopId: shop.id, newStatus: 'APPROVED' })}
                          className="flex items-center gap-1.5 px-3 py-1.5 rounded-lg text-xs font-medium
                                     bg-sky-500/10 text-sky-400 border border-sky-500/20 hover:bg-sky-500/20 transition-colors">
                          <CheckCircle size={12} /> Réactiver
                        </button>
                      )}
                      {shop.status === 'REJECTED' && (
                        <button onClick={() => updateStatus({ shopId: shop.id, newStatus: 'PENDING' })}
                          className="flex items-center gap-1.5 px-3 py-1.5 rounded-lg text-xs font-medium
                                     bg-amber-500/10 text-amber-500 border border-amber-500/20 hover:bg-amber-500/20 transition-colors">
                          <CheckCircle size={12} /> Réexaminer
                        </button>
                      )}
                    </div>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        )}

        {data && data.totalPages > 1 && (
          <div className="flex items-center justify-between px-5 py-3 border-t"
               style={{ borderColor: 'var(--border)', background: 'var(--bg-hover)' }}>
            <p className="text-xs" style={{ color: 'var(--text-muted)' }}>
              {data.totalElements} boutique{data.totalElements > 1 ? 's' : ''}
            </p>
            <div className="flex items-center gap-2">
              {['Préc.', 'Suiv.'].map((label, i) => (
                <button key={label}
                  onClick={() => setPage(p => i === 0 ? p - 1 : p + 1)}
                  disabled={i === 0 ? data.first : data.last}
                  className="px-3 py-1.5 text-xs rounded-lg border disabled:opacity-30 disabled:cursor-not-allowed transition-colors"
                  style={{ borderColor: 'var(--border)', color: 'var(--text-secondary)' }}
                  onMouseEnter={e => (e.currentTarget.style.background = 'var(--bg-hover)')}
                  onMouseLeave={e => (e.currentTarget.style.background = 'transparent')}>
                  {label}
                </button>
              ))}
              <span className="text-xs tabular-nums" style={{ color: 'var(--text-secondary)' }}>
                {page + 1} / {data.totalPages}
              </span>
            </div>
          </div>
        )}
      </div>
    </div>
  )
}
