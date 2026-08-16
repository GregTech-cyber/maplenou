'use client';
import { useState } from 'react';
import { useQuery } from '@tanstack/react-query';
import { api }         from '@/lib/api';
import { DataTable }   from '@/components/commons/DataTable';
import { PageHeader }  from '@/components/commons/PageHeader';
import { AuditLog, PageResponse, ApiResponse } from '@/types';
import { Search, Shield } from 'lucide-react';

const ACTION_COLORS: Record<string, string> = {
  ORDER_PLACED:    'bg-blue-500/15 text-blue-400',
  ORDER_CONFIRMED: 'bg-emerald-500/15 text-emerald-400',
  ORDER_CANCELLED: 'bg-red-500/15 text-red-400',
  SHOP_CREATED:    'bg-violet-500/15 text-violet-400',
  SHOP_APPROVED:   'bg-emerald-500/15 text-emerald-400',
  SHOP_SUSPENDED:  'bg-red-500/15 text-red-400',
  USER_SUSPENDED:  'bg-red-500/15 text-red-400',
  PRODUCT_CREATED: 'bg-cyan-500/15 text-cyan-400',
  LOGIN:           'bg-slate-500/15 text-slate-400',
};

const inputStyle: React.CSSProperties = {
  background: 'var(--bg-hover)', border: '1px solid var(--border)', color: 'var(--text-primary)',
};

function useAuditLogs(page: number, action: string, entityType: string) {
  return useQuery({
    queryKey: ['audit-logs', page, action, entityType],
    queryFn: async () => {
      const params = new URLSearchParams({ page: String(page), size: '25' });
      if (action) params.set('action', action);
      if (entityType) params.set('entityType', entityType);
      const res = await api.get<ApiResponse<PageResponse<AuditLog>>>(`/api/admin/audit-logs?${params}`);
      return res.data.data;
    },
  });
}

export default function AuditLogsPage() {
  const [page, setPage]             = useState(0);
  const [action, setAction]         = useState('');
  const [entityType, setEntityType] = useState('');
  const [search, setSearch]         = useState('');

  const { data, isLoading } = useAuditLogs(page, action, entityType);

  const filtered = (data?.content ?? []).filter(log =>
    !search ||
    log.userEmail?.toLowerCase().includes(search.toLowerCase()) ||
    log.action?.toLowerCase().includes(search.toLowerCase()) ||
    log.entityType?.toLowerCase().includes(search.toLowerCase())
  );

  const columns = [
    {
      key: 'action', header: 'Action',
      render: (log: AuditLog) => (
        <span className={`inline-flex items-center px-2 py-0.5 rounded-md text-xs font-medium ${ACTION_COLORS[log.action] ?? 'bg-slate-500/15 text-slate-400'}`}>
          {log.action.replace(/_/g, ' ')}
        </span>
      ),
    },
    {
      key: 'user', header: 'Utilisateur',
      render: (log: AuditLog) => (
        <div>
          <p className="text-sm" style={{ color: 'var(--text-primary)' }}>{log.userEmail}</p>
          {log.ipAddress && <p className="text-xs font-mono" style={{ color: 'var(--text-muted)' }}>{log.ipAddress}</p>}
        </div>
      ),
    },
    {
      key: 'entity', header: 'Entité',
      render: (log: AuditLog) => (
        <div>
          <p className="text-xs" style={{ color: 'var(--text-secondary)' }}>{log.entityType}</p>
          {log.entityId && <p className="font-mono text-xs" style={{ color: 'var(--text-muted)' }}>#{log.entityId.substring(0, 8)}</p>}
        </div>
      ),
    },
    {
      key: 'details', header: 'Détails',
      render: (log: AuditLog) => (
        <span className="text-xs line-clamp-1 max-w-[200px]" style={{ color: 'var(--text-muted)' }}>
          {log.details ?? '—'}
        </span>
      ),
    },
    {
      key: 'createdAt', header: 'Date',
      render: (log: AuditLog) => (
        <span className="text-xs whitespace-nowrap" style={{ color: 'var(--text-muted)' }}>
          {new Date(log.createdAt).toLocaleString('fr-FR', { dateStyle: 'short', timeStyle: 'short' })}
        </span>
      ),
    },
  ];

  return (
    <div>
      <PageHeader
        title="Journal d'audit"
        description={`${data?.totalElements ?? 0} entrées enregistrées`}
        action={
          <div className="flex items-center gap-1.5 text-xs" style={{ color: 'var(--text-muted)' }}>
            <Shield size={13} /> Lecture seule
          </div>
        }
      />

      <div className="flex gap-3 mb-6 flex-wrap">
        <div className="relative">
          <Search size={15} className="absolute left-3 top-1/2 -translate-y-1/2" style={{ color: 'var(--text-muted)' }} />
          <input value={search} onChange={e => setSearch(e.target.value)} placeholder="Email, action, entité…"
            className="pl-9 pr-4 py-2 rounded-xl text-sm focus:outline-none w-56 transition-colors"
            style={inputStyle} />
        </div>
        <select value={entityType} onChange={e => { setEntityType(e.target.value); setPage(0); }}
          className="px-3 py-2 rounded-xl text-sm focus:outline-none transition-colors" style={inputStyle}>
          <option value="">Toutes entités</option>
          <option value="Order">Commandes</option>
          <option value="Shop">Boutiques</option>
          <option value="Product">Produits</option>
          <option value="User">Utilisateurs</option>
        </select>
      </div>

      <DataTable columns={columns} data={filtered} totalPages={data?.totalPages ?? 1}
        currentPage={page} onPageChange={setPage} isLoading={isLoading}
        emptyMessage="Aucune entrée d'audit trouvée" />
    </div>
  );
}
