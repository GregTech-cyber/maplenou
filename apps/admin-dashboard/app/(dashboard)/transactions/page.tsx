'use client';
import { useState } from 'react';
import { useQuery } from '@tanstack/react-query';
import { api }         from '@/lib/api';
import { DataTable }   from '@/components/commons/DataTable';
import { StatusBadge } from '@/components/commons/StatusBadge';
import { PageHeader }  from '@/components/commons/PageHeader';
import { Transaction, PageResponse, ApiResponse, TransactionStatus, PaymentMethod, PaymentStatus } from '@/types';

const METHOD_LABELS: Record<PaymentMethod, string> = {
  TMONEY: 'T-Money', FLOOZ: 'Flooz', STRIPE: 'Carte',
};
const METHOD_COLORS: Record<PaymentMethod, string> = {
  TMONEY: 'text-blue-400', FLOOZ: 'text-orange-400', STRIPE: 'text-violet-400',
};

const inputStyle: React.CSSProperties = {
  background: 'var(--bg-hover)', border: '1px solid var(--border)', color: 'var(--text-primary)',
};

function useTransactions(page: number, status?: TransactionStatus, method?: PaymentMethod) {
  return useQuery({
    queryKey: ['transactions', page, status, method],
    queryFn: async () => {
      const params = new URLSearchParams({ page: String(page), size: '20' });
      if (status) params.set('status', status);
      if (method) params.set('method', method);
      const res = await api.get<ApiResponse<PageResponse<Transaction>>>(`/api/admin/transactions?${params}`);
      return res.data.data;
    },
  });
}

export default function TransactionsPage() {
  const [page, setPage]     = useState(0);
  const [status, setStatus] = useState<PaymentStatus | ''>('');
  const [method, setMethod] = useState<PaymentMethod | ''>('');

  const { data, isLoading } = useTransactions(page, status || undefined, method || undefined);

  const visibleTotal = (data?.content ?? [])
    .filter(t => t.status === 'SUCCESS')
    .reduce((acc, t) => acc + t.amount, 0);

  const kpis = [
    { label: 'Total (page)', value: `${visibleTotal.toLocaleString('fr-FR')} F`, color: 'text-emerald-500' },
    { label: 'T-Money / Flooz', value: (data?.content ?? []).filter(t => t.method !== 'STRIPE').length, color: 'text-blue-400' },
    { label: 'Stripe', value: (data?.content ?? []).filter(t => t.method === 'STRIPE').length, color: 'text-violet-400' },
  ];

  const columns = [
    {
      key: 'id', header: 'Référence',
      render: (t: Transaction) => (
        <div>
          <p className="font-mono text-xs" style={{ color: 'var(--text-primary)' }}>{t.providerReference ?? '—'}</p>
          <p className="font-mono text-xs" style={{ color: 'var(--text-muted)' }}>#{t.id.substring(0, 8)}</p>
        </div>
      ),
    },
    {
      key: 'order', header: 'Commande',
      render: (t: Transaction) => (
        <span className="font-mono text-xs" style={{ color: 'var(--text-secondary)' }}>
          #{t.orderId.substring(0, 8).toUpperCase()}
        </span>
      ),
    },
    {
      key: 'amount', header: 'Montant',
      render: (t: Transaction) => (
        <span className={`font-semibold ${t.status === 'SUCCESS' ? 'text-emerald-500' : ''}`}
              style={t.status !== 'SUCCESS' ? { color: 'var(--text-secondary)' } : undefined}>
          {t.amount.toLocaleString('fr-FR')} F
        </span>
      ),
    },
    {
      key: 'method', header: 'Moyen',
      render: (t: Transaction) => (
        <span className={`text-sm font-medium ${METHOD_COLORS[t.method]}`}>{METHOD_LABELS[t.method]}</span>
      ),
    },
    {
      key: 'status', header: 'Statut',
      render: (t: Transaction) => <StatusBadge status={t.status} />,
    },
    {
      key: 'createdAt', header: 'Date',
      render: (t: Transaction) => (
        <span className="text-xs" style={{ color: 'var(--text-muted)' }}>
          {new Date(t.createdAt).toLocaleString('fr-FR', { dateStyle: 'short', timeStyle: 'short' })}
        </span>
      ),
    },
  ];

  return (
    <div>
      <PageHeader title="Transactions" description={`${data?.totalElements ?? 0} transactions`} />

      <div className="grid grid-cols-3 gap-4 mb-6">
        {kpis.map(k => (
          <div key={k.label} className="p-4 rounded-xl border" style={{ background: 'var(--bg-surface)', borderColor: 'var(--border)' }}>
            <p className="text-xs mb-1" style={{ color: 'var(--text-muted)' }}>{k.label}</p>
            <p className={`text-lg font-semibold ${k.color}`}>{k.value}</p>
          </div>
        ))}
      </div>

      <div className="flex gap-3 mb-6">
        <select value={status} onChange={e => { setStatus(e.target.value as TransactionStatus | ''); setPage(0); }}
          className="px-3 py-2 rounded-xl text-sm focus:outline-none transition-colors" style={inputStyle}>
          <option value="">Tous statuts</option>
          <option value="SUCCESS">Réussis</option>
          <option value="FAILED">Échoués</option>
          <option value="PENDING">En attente</option>
          <option value="REFUNDED">Remboursés</option>
        </select>
        <select value={method} onChange={e => { setMethod(e.target.value as PaymentMethod | ''); setPage(0); }}
          className="px-3 py-2 rounded-xl text-sm focus:outline-none transition-colors" style={inputStyle}>
          <option value="">Tous moyens</option>
          <option value="TMONEY">T-Money</option>
          <option value="FLOOZ">Flooz</option>
          <option value="STRIPE">Stripe</option>
        </select>
      </div>

      <DataTable columns={columns} data={data?.content ?? []} totalPages={data?.totalPages ?? 1}
        currentPage={page} onPageChange={setPage} isLoading={isLoading} emptyMessage="Aucune transaction trouvée" />
    </div>
  );
}