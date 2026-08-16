import { cn } from '@/lib/utils';

const STATUS_CONFIG: Record<string, { label: string; className: string }> = {
    // Shop
    PENDING:    { label: 'En attente', className: 'bg-amber-500/15 text-amber-400 border-amber-500/30' },
    APPROVED:   { label: 'Approuvée',  className: 'bg-emerald-500/15 text-emerald-400 border-emerald-500/30' },
    SUSPENDED:  { label: 'Suspendue',  className: 'bg-red-500/15 text-red-400 border-red-500/30' },
    // Order
    CONFIRMED:  { label: 'Confirmée',  className: 'bg-blue-500/15 text-blue-400 border-blue-500/30' },
    PROCESSING: { label: 'En prépa.',  className: 'bg-violet-500/15 text-violet-400 border-violet-500/30' },
    SHIPPED:    { label: 'Expédiée',   className: 'bg-cyan-500/15 text-cyan-400 border-cyan-500/30' },
    DELIVERED:  { label: 'Livrée',     className: 'bg-emerald-500/15 text-emerald-400 border-emerald-500/30' },
    CANCELLED:  { label: 'Annulée',    className: 'bg-red-500/15 text-red-400 border-red-500/30' },
    REFUNDED:   { label: 'Remboursée', className: 'bg-slate-500/15 text-slate-400 border-slate-500/30' },
    // Payment
    SUCCESS:    { label: 'Réussi',     className: 'bg-emerald-500/15 text-emerald-400 border-emerald-500/30' },
    FAILED:     { label: 'Échoué',     className: 'bg-red-500/15 text-red-400 border-red-500/30' },
    // User/Product
    ACTIVE:        { label: 'Actif',       className: 'bg-emerald-500/15 text-emerald-400 border-emerald-500/30' },
    INACTIVE:      { label: 'Inactif',     className: 'bg-slate-500/15 text-slate-400 border-slate-500/30' },
    OUT_OF_STOCK:  { label: 'Rupture',     className: 'bg-orange-500/15 text-orange-400 border-orange-500/30' },
};

export function StatusBadge({ status }: { status: string }) {
    const config = STATUS_CONFIG[status] ?? { label: status, className: 'bg-slate-500/15 text-slate-400 border-slate-500/30' };
    return (
        <span className={cn('inline-flex items-center px-2 py-0.5 rounded-md text-xs font-medium border', config.className)}>
      {config.label}
    </span>
    );
}