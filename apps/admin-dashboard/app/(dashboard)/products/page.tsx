'use client';

import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query';
import { useState } from 'react';
import { toast } from 'sonner';
import { CheckCircle, XCircle, Package, Search, AlertCircle } from 'lucide-react';
import { api } from '@/lib/api';
import { formatDate } from '@/lib/utils';
import { DataTable } from '@/components/commons/DataTable';
import { StatusBadge } from '@/components/commons/StatusBadge';
import { PageHeader } from '@/components/commons/PageHeader';
import type { ApiResponse, PageResponse, Product, ProductStatus } from '@/types';

// Labels des statuts
const STATUS_LABELS: Record<ProductStatus, string> = {
  DRAFT: 'Brouillon',
  PENDING: 'En attente',
  APPROVED: 'Approuvé',
  REJECTED: 'Rejeté',
  SUSPENDED: 'Suspendu',
  OUT_OF_STOCK: 'Rupture',
};

// Styles des statuts
const STATUS_STYLES: Record<ProductStatus, string> = {
  DRAFT: 'bg-stone-500/10 text-stone-400 border border-stone-500/20',
  PENDING: 'bg-amber-500/10 text-amber-500 border border-amber-500/20',
  APPROVED: 'bg-emerald-500/10 text-emerald-500 border border-emerald-500/20',
  REJECTED: 'bg-red-500/10 text-red-400 border border-red-500/20',
  SUSPENDED: 'bg-slate-500/10 text-slate-400 border border-slate-500/20',
  OUT_OF_STOCK: 'bg-orange-500/10 text-orange-400 border border-orange-500/20',
};

// Messages toast
const TOAST_MESSAGES: Record<ProductStatus, string> = {
  DRAFT: 'Produit en brouillon',
  PENDING: 'Produit en attente',
  APPROVED: 'Produit approuvé',
  REJECTED: 'Produit rejeté',
  SUSPENDED: 'Produit suspendu',
  OUT_OF_STOCK: 'Produit en rupture',
};

const inputStyle: React.CSSProperties = {
  background: 'var(--bg-hover)',
  border: '1px solid var(--border)',
  color: 'var(--text-primary)',
};

function useProducts(page: number, status?: ProductStatus, search?: string) {
  return useQuery({
    queryKey: ['admin-products', page, status, search],
    queryFn: async () => {
      const params: Record<string, any> = { page, size: 20 };
      if (status) params.status = status;
      if (search) params.search = search;
      const { data } = await api.get<ApiResponse<PageResponse<Product>>>('/api/admin/products', { params });
      return data.data;
    },
  });
}

export default function ProductsPage() {
  const queryClient = useQueryClient();
  const [search, setSearch] = useState('');
  const [status, setStatus] = useState<ProductStatus | ''>('');
  const [page, setPage] = useState(0);

  const { data, isLoading } = useProducts(page, status || undefined, search || undefined);

  const { mutate: updateStatus } = useMutation({
    mutationFn: async ({ productId, newStatus }: { productId: string; newStatus: ProductStatus }) => {
      await api.patch(`/api/admin/products/${productId}/status`, { status: newStatus });
    },
    onSuccess: (_, { newStatus }) => {
      queryClient.invalidateQueries({ queryKey: ['admin-products'] });
      toast.success(TOAST_MESSAGES[newStatus]);
    },
    onError: () => toast.error('Impossible de modifier le statut'),
  });

  return (
    <div className="space-y-5">
      <PageHeader title="Produits" description={`${data?.totalElements ?? 0} produits au catalogue`} />

      {/* Filtres */}
      <div className="flex flex-col sm:flex-row gap-3">
        <div className="relative flex-1">
          <Search size={14} className="absolute left-3 top-1/2 -translate-y-1/2" style={{ color: 'var(--text-muted)' }} />
          <input
            value={search}
            onChange={e => { setSearch(e.target.value); setPage(0); }}
            placeholder="Rechercher un produit…"
            className="w-full pl-9 pr-4 py-2 rounded-xl text-sm focus:outline-none transition-colors"
            style={inputStyle}
          />
        </div>
        <select
          value={status}
          onChange={e => { setStatus(e.target.value as ProductStatus | ''); setPage(0); }}
          className="px-3 py-2 rounded-xl text-sm focus:outline-none transition-colors"
          style={inputStyle}
        >
          <option value="">Tous les statuts</option>
          <option value="PENDING">En attente</option>
          <option value="APPROVED">Approuvés</option>
          <option value="REJECTED">Rejetés</option>
          <option value="SUSPENDED">Suspendus</option>
          <option value="OUT_OF_STOCK">Rupture</option>
          <option value="DRAFT">Brouillons</option>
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
            <Package size={32} className="mb-2 opacity-30" />
            <p className="text-sm">Aucun produit trouvé</p>
          </div>
        ) : (
          <table className="w-full text-sm">
            <thead>
              <tr className="border-b" style={{ borderColor: 'var(--border)', background: 'var(--bg-hover)' }}>
                <th className="text-left px-5 py-3 text-xs font-medium uppercase tracking-wide" style={{ color: 'var(--text-muted)' }}>Produit</th>
                <th className="text-left px-4 py-3 text-xs font-medium uppercase tracking-wide" style={{ color: 'var(--text-muted)' }}>Boutique</th>
                <th className="text-left px-4 py-3 text-xs font-medium uppercase tracking-wide" style={{ color: 'var(--text-muted)' }}>Prix</th>
                <th className="text-left px-4 py-3 text-xs font-medium uppercase tracking-wide" style={{ color: 'var(--text-muted)' }}>Stock</th>
                <th className="text-left px-4 py-3 text-xs font-medium uppercase tracking-wide" style={{ color: 'var(--text-muted)' }}>Créé le</th>
                <th className="text-left px-4 py-3 text-xs font-medium uppercase tracking-wide" style={{ color: 'var(--text-muted)' }}>Statut</th>
                <th className="text-right px-5 py-3 text-xs font-medium uppercase tracking-wide" style={{ color: 'var(--text-muted)' }}>Actions</th>
                </tr>
            </thead>
            <tbody>
              {data.content.map(product => (
                <tr key={product.id} className="border-b transition-colors" style={{ borderColor: 'var(--border)' }}
                  onMouseEnter={e => (e.currentTarget.style.background = 'var(--bg-hover)')}
                  onMouseLeave={e => (e.currentTarget.style.background = 'transparent')}>

                  <td className="px-5 py-4">
                    <div className="flex items-center gap-3">
                      <div className="w-8 h-8 rounded-lg bg-amber-500/10 border border-amber-500/20 flex items-center justify-center shrink-0">
                        {product.primaryImageUrl
                          ? <img src={product.primaryImageUrl} alt="" className="w-full h-full object-cover rounded-lg" />
                          : <Package size={14} className="text-amber-500" />}
                      </div>
                      <div>
                        <p className="font-medium" style={{ color: 'var(--text-primary)' }}>{product.name}</p>
                        <p className="text-xs truncate max-w-[200px]" style={{ color: 'var(--text-muted)' }}>{product.categoryName}</p>
                      </div>
                    </div>
                  </td>

                  <td className="px-4 py-4">
                    <p style={{ color: 'var(--text-secondary)' }}>{product.shopName}</p>
                    <p className="text-xs" style={{ color: 'var(--text-muted)' }}>ID: {product.shopId?.slice(0, 8)}...</p>
                  </td>

                  <td className="px-4 py-4">
                    {product.discountPrice ? (
                      <>
                        <span className="text-amber-500 font-medium">{product.discountPrice.toLocaleString('fr-FR')} F</span>
                        <span className="text-xs line-through ml-1" style={{ color: 'var(--text-muted)' }}>
                          {product.price.toLocaleString('fr-FR')} F
                        </span>
                      </>
                    ) : (
                      <span style={{ color: 'var(--text-secondary)' }}>{product.price.toLocaleString('fr-FR')} F</span>
                    )}
                  </td>

                  <td className="px-4 py-4">
                    <span className={`font-medium ${product.stockQuantity === 0 ? 'text-red-400' :
                      product.stockQuantity < 5 ? 'text-amber-500' : ''
                      }`} style={product.stockQuantity >= 5 ? { color: 'var(--text-secondary)' } : undefined}>
                      {product.stockQuantity}
                    </span>
                  </td>

                  <td className="px-4 py-4 text-xs" style={{ color: 'var(--text-secondary)' }}>
                    {formatDate(product.createdAt)}
                  </td>

                  <td className="px-4 py-4">
                    <span className={`inline-flex px-2.5 py-1 rounded-lg text-xs font-medium ${STATUS_STYLES[product.status]}`}>
                      {STATUS_LABELS[product.status]}
                    </span>
                  </td>

                  <td className="px-5 py-4">
                    <div className="flex items-center justify-end gap-2">
                      {/* PENDING → Approuver ou Rejeter */}
                      {product.status === 'PENDING' && (<>
                        <button onClick={() => updateStatus({ productId: product.id, newStatus: 'APPROVED' })}
                          className="flex items-center gap-1.5 px-3 py-1.5 rounded-lg text-xs font-medium
                                     bg-emerald-500/10 text-emerald-500 border border-emerald-500/20 hover:bg-emerald-500/20 transition-colors">
                          <CheckCircle size={12} /> Approuver
                        </button>
                        <button onClick={() => updateStatus({ productId: product.id, newStatus: 'REJECTED' })}
                          className="flex items-center gap-1.5 px-3 py-1.5 rounded-lg text-xs font-medium
                                     bg-red-500/10 text-red-400 border border-red-500/20 hover:bg-red-500/20 transition-colors">
                          <XCircle size={12} /> Rejeter
                        </button>
                      </>)}

                      {/* APPROVED → Suspendre */}
                      {product.status === 'APPROVED' && (
                        <button onClick={() => updateStatus({ productId: product.id, newStatus: 'SUSPENDED' })}
                          className="flex items-center gap-1.5 px-3 py-1.5 rounded-lg text-xs font-medium
                                     bg-orange-500/10 text-orange-400 border border-orange-500/20 hover:bg-orange-500/20 transition-colors">
                          <XCircle size={12} /> Suspendre
                        </button>
                      )}

                      {/* SUSPENDED → Réactiver ou Rejeter */}
                      {product.status === 'SUSPENDED' && (<>
                        <button onClick={() => updateStatus({ productId: product.id, newStatus: 'APPROVED' })}
                          className="flex items-center gap-1.5 px-3 py-1.5 rounded-lg text-xs font-medium
                                     bg-sky-500/10 text-sky-400 border border-sky-500/20 hover:bg-sky-500/20 transition-colors">
                          <CheckCircle size={12} /> Réactiver
                        </button>
                        <button onClick={() => updateStatus({ productId: product.id, newStatus: 'REJECTED' })}
                          className="flex items-center gap-1.5 px-3 py-1.5 rounded-lg text-xs font-medium
                                     bg-red-500/10 text-red-400 border border-red-500/20 hover:bg-red-500/20 transition-colors">
                          <XCircle size={12} /> Rejeter
                        </button>
                      </>)}

                      {/* REJECTED → Réexaminer */}
                      {product.status === 'REJECTED' && (
                        <button onClick={() => updateStatus({ productId: product.id, newStatus: 'PENDING' })}
                          className="flex items-center gap-1.5 px-3 py-1.5 rounded-lg text-xs font-medium
                                     bg-amber-500/10 text-amber-500 border border-amber-500/20 hover:bg-amber-500/20 transition-colors">
                          <AlertCircle size={12} /> Réexaminer
                        </button>
                      )}

                      {/* DRAFT → Rien pour l'instant */}
                    </div>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        )}

        {/* Pagination */}
        {data && data.totalPages > 1 && (
          <div className="flex items-center justify-between px-5 py-3 border-t"
            style={{ borderColor: 'var(--border)', background: 'var(--bg-hover)' }}>
            <p className="text-xs" style={{ color: 'var(--text-muted)' }}>
              {data.totalElements} produit{data.totalElements > 1 ? 's' : ''}
            </p>
            <div className="flex items-center gap-2">
              <button
                onClick={() => setPage(p => p - 1)}
                disabled={data.first}
                className="px-3 py-1.5 text-xs rounded-lg border disabled:opacity-30 disabled:cursor-not-allowed transition-colors"
                style={{ borderColor: 'var(--border)', color: 'var(--text-secondary)' }}
                onMouseEnter={e => (e.currentTarget.style.background = 'var(--bg-hover)')}
                onMouseLeave={e => (e.currentTarget.style.background = 'transparent')}
              >
                Préc.
              </button>
              <span className="text-xs tabular-nums" style={{ color: 'var(--text-secondary)' }}>
                {page + 1} / {data.totalPages}
              </span>
              <button
                onClick={() => setPage(p => p + 1)}
                disabled={data.last}
                className="px-3 py-1.5 text-xs rounded-lg border disabled:opacity-30 disabled:cursor-not-allowed transition-colors"
                style={{ borderColor: 'var(--border)', color: 'var(--text-secondary)' }}
                onMouseEnter={e => (e.currentTarget.style.background = 'var(--bg-hover)')}
                onMouseLeave={e => (e.currentTarget.style.background = 'transparent')}
              >
                Suiv.
              </button>
            </div>
          </div>
        )}
      </div>
    </div>
  );
}