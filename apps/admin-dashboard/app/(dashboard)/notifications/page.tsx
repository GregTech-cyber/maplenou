'use client';
import { useState } from 'react';
import { useMutation } from '@tanstack/react-query';
import { api }        from '@/lib/api';
import { PageHeader } from '@/components/commons/PageHeader';
import { Send, Users, CheckCircle2 } from 'lucide-react';
import { toast } from 'sonner';

const TOPICS = [
  { value: 'all-users', label: 'Tous les utilisateurs', icon: '🌍' },
  { value: 'buyers',    label: 'Acheteurs uniquement',  icon: '🛒' },
  { value: 'sellers',   label: 'Vendeurs uniquement',   icon: '🏪' },
];

interface BroadcastPayload { topic: string; title: string; body: string; }

const inputStyle: React.CSSProperties = {
  background: 'var(--bg-hover)', border: '1px solid var(--border)', color: 'var(--text-primary)',
};

export default function NotificationsPage() {
  const [topic, setTopic] = useState('all-users');
  const [title, setTitle] = useState('');
  const [body, setBody]   = useState('');
  const [sent, setSent]   = useState(false);

  const { mutate: sendBroadcast, isPending } = useMutation({
    mutationFn: (payload: BroadcastPayload) => api.post('/api/notifications/admin/broadcast', payload),
    onSuccess: () => {
      toast.success('Notification envoyée avec succès !');
      setSent(true);
      setTimeout(() => { setSent(false); setTitle(''); setBody(''); }, 3000);
    },
    onError: () => toast.error("Erreur lors de l'envoi"),
  });

  const handleSubmit = () => {
    if (!title.trim() || !body.trim()) { toast.error('Titre et message sont requis'); return; }
    sendBroadcast({ topic, title: title.trim(), body: body.trim() });
  };

  const selectedTopic = TOPICS.find(t => t.value === topic)!;

  return (
    <div>
      <PageHeader title="Notifications" description="Envoyez une notification push à vos utilisateurs" />

      <div className="space-y-5">
        {/* Cible */}
        <div>
          <label className="block text-xs font-medium mb-2" style={{ color: 'var(--text-secondary)' }}>
            Destinataires
          </label>
          <div className="grid grid-cols-3 gap-3">
            {TOPICS.map(t => (
              <button key={t.value} onClick={() => setTopic(t.value)}
                className="p-4 rounded-xl border text-left transition-all"
                style={
                  topic === t.value
                    ? { borderColor: 'rgba(245,158,11,0.5)', background: 'rgba(245,158,11,0.10)' }
                    : { borderColor: 'var(--border)', background: 'var(--bg-hover)' }
                }>
                <span className="text-2xl mb-2 block">{t.icon}</span>
                <span className="text-xs font-medium"
                      style={{ color: topic === t.value ? '#f59e0b' : 'var(--text-secondary)' }}>
                  {t.label}
                </span>
              </button>
            ))}
          </div>
        </div>

        {/* Titre */}
        <div>
          <label className="block text-xs font-medium mb-2" style={{ color: 'var(--text-secondary)' }}>
            Titre <span style={{ color: 'var(--text-muted)' }}>({title.length}/60)</span>
          </label>
          <input value={title} onChange={e => setTitle(e.target.value.slice(0, 60))}
            placeholder="Ex : Nouvelle offre disponible 🎉"
            className="w-full px-4 py-3 rounded-xl text-sm focus:outline-none transition-colors"
            style={inputStyle} />
        </div>

        {/* Message */}
        <div>
          <label className="block text-xs font-medium mb-2" style={{ color: 'var(--text-secondary)' }}>
            Message <span style={{ color: 'var(--text-muted)' }}>({body.length}/200)</span>
          </label>
          <textarea value={body} onChange={e => setBody(e.target.value.slice(0, 200))} rows={4}
            placeholder="Contenu de la notification…"
            className="w-full px-4 py-3 rounded-xl text-sm focus:outline-none transition-colors resize-none"
            style={inputStyle} />
        </div>

        {/* Aperçu */}
        {(title || body) && (
          <div className="p-4 rounded-xl border" style={{ background: 'var(--bg-hover)', borderColor: 'var(--border)' }}>
            <p className="text-xs mb-3 flex items-center gap-1.5" style={{ color: 'var(--text-muted)' }}>
              <Users size={12} /> Aperçu — {selectedTopic.label}
            </p>
            <div className="rounded-xl p-3 border" style={{ background: 'var(--bg-surface)', borderColor: 'var(--border)' }}>
              <div className="flex items-start gap-2">
                <div className="w-8 h-8 rounded-lg bg-amber-500/20 flex items-center justify-center flex-shrink-0">
                  <span className="text-sm">🛍️</span>
                </div>
                <div>
                  <p className="text-xs font-semibold" style={{ color: 'var(--text-primary)' }}>{title || 'Titre…'}</p>
                  <p className="text-xs mt-0.5" style={{ color: 'var(--text-secondary)' }}>{body || 'Message…'}</p>
                </div>
              </div>
            </div>
          </div>
        )}

        {/* Bouton */}
        <button onClick={handleSubmit} disabled={isPending || sent || !title || !body}
          className={`w-full flex items-center justify-center gap-2 py-3 rounded-xl text-sm font-semibold transition-all ${
            sent
              ? 'bg-emerald-500/20 text-emerald-400 border border-emerald-500/30'
              : 'bg-amber-500 hover:bg-amber-400 text-black disabled:opacity-40 disabled:cursor-not-allowed'
          }`}>
          {sent ? (
            <><CheckCircle2 size={16} /> Envoyée avec succès</>
          ) : isPending ? (
            <><div className="w-4 h-4 border-2 border-black/30 border-t-black rounded-full animate-spin" /> Envoi en cours…</>
          ) : (
            <><Send size={16} /> Envoyer à {selectedTopic.label}</>
          )}
        </button>
      </div>
    </div>
  );
}
