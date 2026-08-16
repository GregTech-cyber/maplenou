'use client';
import { useState } from 'react';
import { useUsers, useUpdateUserStatus } from '@/hooks/useUsers';
import { DataTable }    from '@/components/commons/DataTable';
import { StatusBadge }  from '@/components/commons/StatusBadge';
import { ConfirmDialog } from '@/components/commons/ConfirmDialog';
import { PageHeader }   from '@/components/commons/PageHeader';
import { User, UserStatus } from '@/types';
import { Search, Shield, ShieldOff } from 'lucide-react';
import { toast } from 'sonner';

const ROLE_LABELS: Record<string, string> = {
  BUYER: 'Acheteur', SELLER: 'Vendeur', ADMIN: 'Admin',
};
const ROLE_COLORS: Record<string, string> = {
  BUYER: 'text-blue-400', SELLER: 'text-violet-400', ADMIN: 'text-amber-400',
};

// Styles partagés pour les inputs/selects adaptatifs au thème
const inputStyle: React.CSSProperties = {
  background:  'var(--bg-hover)',
  border:      '1px solid var(--border)',
  color:       'var(--text-primary)',
};

export default function UsersPage() {
  const [page, setPage]       = useState(0);
  const [role, setRole]       = useState('');
  const [search, setSearch]   = useState('');
  const [confirm, setConfirm] = useState<{ user: User; next: UserStatus } | null>(null);

  const { data, isLoading }                     = useUsers(page, 20, role || undefined);
  const { mutate: updateStatus, isPending }     = useUpdateUserStatus();

  const handleToggle = (user: User) => {
    const next: UserStatus = user.status === 'ACTIVE' ? 'SUSPENDED' : 'ACTIVE';
    setConfirm({ user, next });
  };

  const handleConfirm = () => {
    if (!confirm) return;
    updateStatus(
      { userId: confirm.user.id, status: confirm.next },
      {
        onSuccess: () => {
          toast.success(`Utilisateur ${confirm.next === 'ACTIVE' ? 'réactivé' : 'suspendu'}`);
          setConfirm(null);
        },
        onError: () => toast.error('Une erreur est survenue'),
      }
    );
  };

  const filtered = (data?.content ?? []).filter(u =>
    !search || u.name.toLowerCase().includes(search.toLowerCase()) ||
    u.email.toLowerCase().includes(search.toLowerCase())
  );

  const columns = [
    {
      key: 'user', header: 'Utilisateur',
      render: (u: User) => (
        <div>
          <p className="font-medium" style={{ color: 'var(--text-primary)' }}>{u.name}</p>
          <p className="text-xs" style={{ color: 'var(--text-muted)' }}>{u.email}</p>
        </div>
      ),
    },
    {
      key: 'phone', header: 'Téléphone',
      render: (u: User) => <span style={{ color: 'var(--text-secondary)' }}>{u.phone ?? '—'}</span>,
    },
    {
      key: 'role', header: 'Rôle',
      render: (u: User) => (
        <span className={`text-xs font-medium ${ROLE_COLORS[u.role]}`}>
          {ROLE_LABELS[u.role]}
        </span>
      ),
    },
    {
      key: 'status', header: 'Statut',
      render: (u: User) => <StatusBadge status={u.status} />,
    },
    {
      key: 'createdAt', header: 'Inscrit le',
      render: (u: User) => (
        <span className="text-xs" style={{ color: 'var(--text-muted)' }}>
          {new Date(u.createdAt).toLocaleDateString('fr-FR')}
        </span>
      ),
    },
    {
      key: 'actions', header: '',
      render: (u: User) => u.role !== 'ADMIN' ? (
        <button
          onClick={() => handleToggle(u)}
          className={`flex items-center gap-1.5 px-3 py-1.5 rounded-lg text-xs font-medium transition-colors ${
            u.status === 'ACTIVE'
              ? 'bg-red-500/10 text-red-400 hover:bg-red-500/20'
              : 'bg-emerald-500/10 text-emerald-400 hover:bg-emerald-500/20'
          }`}
        >
          {u.status === 'ACTIVE'
            ? <><ShieldOff size={13} /> Suspendre</>
            : <><Shield size={13} /> Réactiver</>}
        </button>
      ) : null,
    },
  ];

  return (
    <div>
      <PageHeader
        title="Utilisateurs"
        description={`${data?.totalElements ?? 0} utilisateurs enregistrés`}
      />

      <div className="flex gap-3 mb-6">
        <div className="relative flex-1 max-w-xs">
          <Search size={15} className="absolute left-3 top-1/2 -translate-y-1/2" style={{ color: 'var(--text-muted)' }} />
          <input
            value={search}
            onChange={e => setSearch(e.target.value)}
            placeholder="Rechercher…"
            className="w-full pl-9 pr-4 py-2 rounded-xl text-sm focus:outline-none focus:border-amber-500/50 transition-colors"
            style={inputStyle}
          />
        </div>
        <select
          value={role}
          onChange={e => { setRole(e.target.value); setPage(0); }}
          className="px-3 py-2 rounded-xl text-sm focus:outline-none focus:border-amber-500/50 transition-colors"
          style={inputStyle}
        >
          <option value="">Tous les rôles</option>
          <option value="BUYER">Acheteurs</option>
          <option value="SELLER">Vendeurs</option>
          <option value="ADMIN">Admins</option>
        </select>
      </div>

      <DataTable
        columns={columns}
        data={filtered}
        totalPages={data?.totalPages ?? 1}
        currentPage={page}
        onPageChange={setPage}
        isLoading={isLoading}
        emptyMessage="Aucun utilisateur trouvé"
      />

      <ConfirmDialog
        open={!!confirm}
        title={confirm?.next === 'SUSPENDED' ? 'Suspendre cet utilisateur ?' : 'Réactiver cet utilisateur ?'}
        message={`${confirm?.user.name} ${confirm?.next === 'SUSPENDED' ? 'ne pourra plus se connecter.' : 'pourra à nouveau accéder à son compte.'}`}
        confirmLabel={confirm?.next === 'SUSPENDED' ? 'Suspendre' : 'Réactiver'}
        danger={confirm?.next === 'SUSPENDED'}
        onConfirm={handleConfirm}
        onCancel={() => setConfirm(null)}
      />
    </div>
  );
}
