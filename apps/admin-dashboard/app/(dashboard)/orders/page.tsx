'use client';
import { useState } from 'react';
import { useOrders }    from '@/hooks/useOrders';
import { DataTable }    from '@/components/commons/DataTable';
import { StatusBadge }  from '@/components/commons/StatusBadge';
import { PageHeader }   from '@/components/commons/PageHeader';
import { Order, OrderStatus } from '@/types';
import { Eye } from 'lucide-react';

const STATUS_FILTERS = [
  '', 'PENDING', 'CONFIRMED', 'PROCESSING',
  'SHIPPED', 'DELIVERED', 'CANCELLED', 'REFUNDED'
] as const;

const STATUS_LABEL: Record<string, string> = {
  '': 'Toutes', PENDING: 'En attente', CONFIRMED: 'Confirmées',
  PROCESSING: 'En préparation', SHIPPED: 'Expédiées', DELIVERED: 'Livrées',
  CANCELLED: 'Annulées', REFUNDED: 'Remboursées',
};

export default function OrdersPage() {
  const [page, setPage]     = useState(0);
  const [status, setStatus] = useState<OrderStatus | ''>('');
  const [detail, setDetail] = useState<Order | null>(null);

  const { data, isLoading } = useOrders(page, 20, status || undefined);

  const columns = [
    {
      key: 'id', header: 'Commande',
      render: (o: Order) => (
        <span className="font-mono text-xs" style={{ color: 'var(--text-muted)' }}>
          #{o.id.substring(0, 8).toUpperCase()}
        </span>
      ),
    },
    {
      key: 'buyer', header: 'Acheteur',
      render: (o: Order) => (
        <div>
          <p className="text-sm" style={{ color: 'var(--text-primary)' }}>{o.buyerName}</p>
          <p className="text-xs" style={{ color: 'var(--text-muted)' }}>{o.buyerEmail}</p>
        </div>
      ),
    },
    {
      key: 'amount', header: 'Montant',
      render: (o: Order) => (
        <span className="font-medium text-amber-500">
          {o.totalAmount.toLocaleString('fr-FR')} F
        </span>
      ),
    },
    {
      key: 'items', header: 'Articles',
      render: (o: Order) => (
        <span style={{ color: 'var(--text-secondary)' }}>{o.itemCount} article(s)</span>
      ),
    },
    {
      key: 'status', header: 'Statut',
      render: (o: Order) => <StatusBadge status={o.status} />,
    },
    {
      key: 'createdAt', header: 'Date',
      render: (o: Order) => (
        <span className="text-xs" style={{ color: 'var(--text-muted)' }}>
          {new Date(o.createdAt).toLocaleDateString('fr-FR')}
        </span>
      ),
    },
    {
      key: 'actions', header: '',
      render: (o: Order) => (
        <button
          onClick={() => setDetail(o)}
          className="p-1.5 rounded-lg transition-colors"
          style={{ color: 'var(--text-secondary)' }}
          onMouseEnter={e => (e.currentTarget.style.background = 'var(--bg-hover)')}
          onMouseLeave={e => (e.currentTarget.style.background = 'transparent')}
        >
          <Eye size={14} />
        </button>
      ),
    },
  ];

  return (
    <div>
      <PageHeader
        title="Commandes"
        description={`${data?.totalElements ?? 0} commandes au total`}
      />

      <div className="flex gap-2 mb-6 flex-wrap">
        {STATUS_FILTERS.map(s => (
          <button
            key={s}
            onClick={() => { setStatus(s); setPage(0); }}
            className="px-3 py-1.5 rounded-lg text-xs font-medium transition-colors"
            style={
              status === s
                ? { background: '#f59e0b', color: '#000' }
                : { background: 'var(--bg-hover)', color: 'var(--text-secondary)' }
            }
          >
            {STATUS_LABEL[s]}
          </button>
        ))}
      </div>

      <DataTable
        columns={columns}
        data={data?.content ?? []}
        totalPages={data?.totalPages ?? 1}
        currentPage={page}
        onPageChange={setPage}
        isLoading={isLoading}
        emptyMessage="Aucune commande trouvée"
      />

      {detail && (
        <div className="fixed inset-0 z-50 flex items-center justify-end">
          <div className="absolute inset-0 bg-black/60 backdrop-blur-sm" onClick={() => setDetail(null)} />
          <div className="relative border-l w-full max-w-md h-full overflow-y-auto p-6"
               style={{ background: 'var(--bg-surface)', borderColor: 'var(--border)' }}>

            <div className="flex items-center justify-between mb-6">
              <h2 className="text-base font-semibold" style={{ color: 'var(--text-primary)' }}>
                Commande #{detail.id.substring(0, 8).toUpperCase()}
              </h2>
              <StatusBadge status={detail.status} />
            </div>

            <div className="space-y-4">
              {[
                { label: 'Acheteur', content: <><p className="text-sm" style={{ color: 'var(--text-primary)' }}>{detail.buyerName}</p><p className="text-xs mt-0.5" style={{ color: 'var(--text-muted)' }}>{detail.buyerEmail}</p></> },
                { label: 'Adresse de livraison', content: <p className="text-sm" style={{ color: 'var(--text-primary)' }}>{detail.shippingAddress}</p> },
              ].map(({ label, content }) => (
                <div key={label} className="p-4 rounded-xl border" style={{ background: 'var(--bg-hover)', borderColor: 'var(--border)' }}>
                  <p className="text-xs mb-2" style={{ color: 'var(--text-muted)' }}>{label}</p>
                  {content}
                </div>
              ))}

              {detail.note && (
                <div className="p-4 rounded-xl border" style={{ background: 'var(--bg-hover)', borderColor: 'var(--border)' }}>
                  <p className="text-xs mb-1" style={{ color: 'var(--text-muted)' }}>Note</p>
                  <p className="text-sm" style={{ color: 'var(--text-secondary)' }}>{detail.note}</p>
                </div>
              )}

              <div className="p-4 rounded-xl border" style={{ background: 'var(--bg-hover)', borderColor: 'var(--border)' }}>
                <div className="flex items-center justify-between">
                  <p className="text-xs" style={{ color: 'var(--text-muted)' }}>{detail.itemCount} article(s)</p>
                  <p className="text-sm font-semibold text-amber-500">{detail.totalAmount.toLocaleString('fr-FR')} FCFA</p>
                </div>
              </div>

              <div className="p-4 rounded-xl border space-y-2" style={{ background: 'var(--bg-hover)', borderColor: 'var(--border)' }}>
                {[
                  { label: 'Créée le', value: new Date(detail.createdAt).toLocaleString('fr-FR') },
                  { label: 'Dernière mise à jour', value: new Date(detail.updatedAt).toLocaleString('fr-FR') },
                ].map(({ label, value }) => (
                  <div key={label} className="flex justify-between text-xs">
                    <span style={{ color: 'var(--text-muted)' }}>{label}</span>
                    <span style={{ color: 'var(--text-secondary)' }}>{value}</span>
                  </div>
                ))}
              </div>
            </div>
          </div>
        </div>
      )}
    </div>
  );
}
