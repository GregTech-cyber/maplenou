'use client'

import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query'
import { useState } from 'react'
import { toast } from 'sonner'
import { Plus, Pencil, Trash2, Tag, ChevronRight, X, Check } from 'lucide-react'
import { api } from '@/lib/api'

interface Category {
  id: string; name: string; slug: string; iconUrl?: string; parentId?: string; children: Category[];
}
interface CategoryRequest {
  name: string; slug: string; iconUrl?: string; parentId?: string;
}

function slugify(str: string) {
  return str.toLowerCase().normalize('NFD')
    .replace(/[\u0300-\u036f]/g, '').replace(/[^a-z0-9]+/g, '-').replace(/(^-|-$)/g, '')
}

const inputStyle: React.CSSProperties = {
  background: 'var(--bg-hover)', border: '1px solid var(--border)', color: 'var(--text-primary)',
}

function CategoryModal({ initial, categories, onClose, onSave, isSaving }: {
  initial?: Category; categories: Category[]; onClose: () => void;
  onSave: (data: CategoryRequest) => void; isSaving: boolean;
}) {
  const [name, setName]               = useState(initial?.name ?? '')
  const [slug, setSlug]               = useState(initial?.slug ?? '')
  const [iconUrl, setIconUrl]         = useState(initial?.iconUrl ?? '')
  const [parentId, setParentId]       = useState(initial?.parentId ?? '')
  const [slugTouched, setSlugTouched] = useState(!!initial)

  function handleNameChange(v: string) {
    setName(v)
    if (!slugTouched) setSlug(slugify(v))
  }

  const flatCategories = categories.flatMap(c => [
    c, ...c.children.map(ch => ({ ...ch, name: `— ${ch.name}` })),
  ]).filter(c => c.id !== initial?.id)

  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center p-4 bg-black/60 backdrop-blur-sm">
      <div className="w-full max-w-md rounded-2xl shadow-2xl border"
           style={{ background: 'var(--bg-surface)', borderColor: 'var(--border)' }}>
        <div className="flex items-center justify-between px-6 py-4 border-b" style={{ borderColor: 'var(--border)' }}>
          <h2 className="text-sm font-semibold" style={{ color: 'var(--text-primary)' }}>
            {initial ? 'Modifier la catégorie' : 'Nouvelle catégorie'}
          </h2>
          <button onClick={onClose} className="p-1.5 rounded-lg transition-colors"
                  style={{ color: 'var(--text-secondary)' }}
                  onMouseEnter={e => (e.currentTarget.style.background = 'var(--bg-hover)')}
                  onMouseLeave={e => (e.currentTarget.style.background = 'transparent')}>
            <X size={16} />
          </button>
        </div>
        <div className="px-6 py-5 space-y-4">
          {[
            { label: 'Nom', required: true, value: name, onChange: (v: string) => handleNameChange(v), placeholder: 'Ex: Vêtements', mono: false },
            { label: 'Slug', required: true, value: slug, onChange: (v: string) => { setSlug(v); setSlugTouched(true) }, placeholder: 'vetements', mono: true },
            { label: 'URL icône', required: false, value: iconUrl, onChange: (v: string) => setIconUrl(v), placeholder: 'https://…', mono: false },
          ].map(({ label, required, value, onChange, placeholder, mono }) => (
            <div key={label}>
              <label className="block text-xs font-medium mb-1.5" style={{ color: 'var(--text-secondary)' }}>
                {label} {required ? <span className="text-red-400">*</span> : <span style={{ color: 'var(--text-muted)' }}>(optionnel)</span>}
              </label>
              <input value={value} onChange={e => onChange(e.target.value)} placeholder={placeholder}
                className={`w-full px-3 py-2 rounded-xl text-sm focus:outline-none transition-colors ${mono ? 'font-mono' : ''}`}
                style={inputStyle} />
            </div>
          ))}
          <div>
            <label className="block text-xs font-medium mb-1.5" style={{ color: 'var(--text-secondary)' }}>
              Catégorie parente <span style={{ color: 'var(--text-muted)' }}>(optionnel)</span>
            </label>
            <select value={parentId} onChange={e => setParentId(e.target.value)}
              className="w-full px-3 py-2 rounded-xl text-sm focus:outline-none transition-colors" style={inputStyle}>
              <option value="">— Racine (aucun parent)</option>
              {flatCategories.map(c => <option key={c.id} value={c.id}>{c.name}</option>)}
            </select>
          </div>
        </div>
        <div className="flex items-center justify-end gap-3 px-6 py-4 border-t" style={{ borderColor: 'var(--border)' }}>
          <button onClick={onClose} className="px-4 py-2 text-xs rounded-xl border transition-colors"
                  style={{ borderColor: 'var(--border)', color: 'var(--text-secondary)' }}
                  onMouseEnter={e => (e.currentTarget.style.background = 'var(--bg-hover)')}
                  onMouseLeave={e => (e.currentTarget.style.background = 'transparent')}>
            Annuler
          </button>
          <button onClick={() => onSave({ name, slug, iconUrl: iconUrl || undefined, parentId: parentId || undefined })}
            disabled={isSaving || !name.trim() || !slug.trim()}
            className="flex items-center gap-1.5 px-4 py-2 text-xs rounded-xl font-medium
                       bg-amber-500 text-black hover:bg-amber-400 disabled:opacity-40 disabled:cursor-not-allowed transition-colors">
            {isSaving ? <div className="w-3 h-3 border border-black border-t-transparent rounded-full animate-spin" /> : <Check size={12} />}
            {initial ? 'Enregistrer' : 'Créer'}
          </button>
        </div>
      </div>
    </div>
  )
}

function CategoryRow({ category, depth = 0, allCategories, onEdit, onDelete }: {
  category: Category; depth?: number; allCategories: Category[];
  onEdit: (c: Category) => void; onDelete: (c: Category) => void;
}) {
  const [open, setOpen] = useState(true)
  const hasChildren = category.children.length > 0

  return (
    <>
      <tr className="border-b group transition-colors" style={{ borderColor: 'var(--border)' }}
          onMouseEnter={e => (e.currentTarget.style.background = 'var(--bg-hover)')}
          onMouseLeave={e => (e.currentTarget.style.background = 'transparent')}>
        <td className="px-5 py-3.5">
          <div className="flex items-center gap-2" style={{ paddingLeft: depth * 20 }}>
            {hasChildren ? (
              <button onClick={() => setOpen(o => !o)} className="p-0.5 rounded transition-colors"
                      style={{ color: 'var(--text-muted)' }}>
                <ChevronRight size={14} className={`transition-transform ${open ? 'rotate-90' : ''}`} />
              </button>
            ) : (
              <span className="w-5 text-xs pl-1" style={{ color: 'var(--text-muted)' }}>·</span>
            )}
            {category.iconUrl ? (
              <img src={category.iconUrl} alt="" className="w-5 h-5 object-contain opacity-80" />
            ) : (
              <div className="w-5 h-5 rounded bg-amber-500/10 border border-amber-500/20 flex items-center justify-center shrink-0">
                <Tag size={10} className="text-amber-500" />
              </div>
            )}
            <span className="text-sm font-medium" style={{ color: 'var(--text-primary)' }}>{category.name}</span>
            {hasChildren && <span className="text-xs" style={{ color: 'var(--text-muted)' }}>({category.children.length})</span>}
          </div>
        </td>
        <td className="px-4 py-3.5">
          <span className="text-xs font-mono" style={{ color: 'var(--text-muted)' }}>{category.slug}</span>
        </td>
        <td className="px-4 py-3.5">
          <span className={`inline-flex px-2 py-0.5 rounded text-xs ${
            depth === 0
              ? 'bg-amber-500/10 text-amber-500 border border-amber-500/20'
              : 'bg-slate-500/10 text-slate-400 border border-slate-500/20'
          }`}>
            {depth === 0 ? 'Racine' : 'Sous-catégorie'}
          </span>
        </td>
        <td className="px-5 py-3.5">
          <div className="flex items-center justify-end gap-2 opacity-0 group-hover:opacity-100 transition-opacity">
            <button onClick={() => onEdit(category)}
              className="flex items-center gap-1 px-2.5 py-1.5 rounded-lg text-xs border transition-colors"
              style={{ borderColor: 'var(--border)', color: 'var(--text-secondary)' }}
              onMouseEnter={e => (e.currentTarget.style.background = 'var(--bg-hover)')}
              onMouseLeave={e => (e.currentTarget.style.background = 'transparent')}>
              <Pencil size={11} /> Modifier
            </button>
            <button onClick={() => onDelete(category)}
              className="flex items-center gap-1 px-2.5 py-1.5 rounded-lg text-xs
                         bg-red-500/10 text-red-400 border border-red-500/20 hover:bg-red-500/20 transition-colors">
              <Trash2 size={11} /> Supprimer
            </button>
          </div>
        </td>
      </tr>
      {open && hasChildren && category.children.map(child => (
        <CategoryRow key={child.id} category={child} depth={depth + 1}
          allCategories={allCategories} onEdit={onEdit} onDelete={onDelete} />
      ))}
    </>
  )
}

export default function CategoriesPage() {
  const queryClient = useQueryClient()
  const [modal, setModal]       = useState<'create' | Category | null>(null)
  const [deleting, setDeleting] = useState<Category | null>(null)

  const { data: categories = [], isLoading } = useQuery<Category[]>({
    queryKey: ['categories'],
    queryFn: async () => { const { data } = await api.get('/api/admin/categories'); return data.data },
  })

  const { mutate: create, isPending: isCreating } = useMutation({
    mutationFn: (body: CategoryRequest) => api.post('/api/admin/categories', body),
    onSuccess: () => { queryClient.invalidateQueries({ queryKey: ['categories'] }); toast.success('Catégorie créée'); setModal(null) },
    onError: () => toast.error('Impossible de créer la catégorie'),
  })
  const { mutate: update, isPending: isUpdating } = useMutation({
    mutationFn: ({ id, body }: { id: string; body: CategoryRequest }) => api.put(`/api/admin/categories/${id}`, body),
    onSuccess: () => { queryClient.invalidateQueries({ queryKey: ['categories'] }); toast.success('Catégorie mise à jour'); setModal(null) },
    onError: () => toast.error('Impossible de modifier la catégorie'),
  })
  const { mutate: deleteCat, isPending: isDeleting } = useMutation({
    mutationFn: (id: string) => api.delete(`/api/admin/categories/${id}`),
    onSuccess: () => { queryClient.invalidateQueries({ queryKey: ['categories'] }); toast.success('Catégorie supprimée'); setDeleting(null) },
    onError: () => toast.error('Impossible de supprimer la catégorie'),
  })

  const totalCount = categories.reduce((acc, c) => acc + 1 + c.children.length, 0)

  return (
    <div className="max-w-4xl space-y-5">
      <div className="flex items-center justify-between">
        <p className="text-xs" style={{ color: 'var(--text-muted)' }}>
          {totalCount} catégorie{totalCount > 1 ? 's' : ''} au total
        </p>
        <button onClick={() => setModal('create')}
          className="flex items-center gap-1.5 px-3.5 py-2 rounded-xl text-xs font-medium
                     bg-amber-500 text-black hover:bg-amber-400 transition-colors">
          <Plus size={14} /> Nouvelle catégorie
        </button>
      </div>

      <div className="border rounded-2xl overflow-hidden" style={{ borderColor: 'var(--border)' }}>
        {isLoading ? (
          <div className="flex items-center justify-center h-48">
            <div className="w-6 h-6 border-2 border-amber-500 border-t-transparent rounded-full animate-spin" />
          </div>
        ) : !categories.length ? (
          <div className="flex flex-col items-center justify-center h-48" style={{ color: 'var(--text-muted)' }}>
            <Tag size={32} className="mb-2 opacity-30" />
            <p className="text-sm">Aucune catégorie</p>
            <button onClick={() => setModal('create')} className="mt-3 text-xs text-amber-500 hover:text-amber-400 transition-colors">
              Créer la première
            </button>
          </div>
        ) : (
          <table className="w-full text-sm">
            <thead>
              <tr className="border-b" style={{ borderColor: 'var(--border)', background: 'var(--bg-hover)' }}>
                {['Nom', 'Slug', 'Type', 'Actions'].map((h, i) => (
                  <th key={h} className={`${i === 3 ? 'text-right px-5' : 'text-left px-4'} py-3 text-xs font-medium uppercase tracking-wide`}
                      style={{ color: 'var(--text-muted)' }}>{h}</th>
                ))}
              </tr>
            </thead>
            <tbody>
              {categories.map(cat => (
                <CategoryRow key={cat.id} category={cat} allCategories={categories}
                  onEdit={c => setModal(c)} onDelete={c => setDeleting(c)} />
              ))}
            </tbody>
          </table>
        )}
      </div>

      {modal && (
        <CategoryModal
          initial={modal === 'create' ? undefined : modal as Category}
          categories={categories} onClose={() => setModal(null)}
          isSaving={isCreating || isUpdating}
          onSave={data => { if (modal === 'create') create(data); else update({ id: (modal as Category).id, body: data }) }} />
      )}

      {deleting && (
        <div className="fixed inset-0 z-50 flex items-center justify-center p-4 bg-black/60 backdrop-blur-sm">
          <div className="w-full max-w-sm rounded-2xl shadow-2xl p-6 border"
               style={{ background: 'var(--bg-surface)', borderColor: 'var(--border)' }}>
            <div className="flex items-center justify-center w-12 h-12 rounded-full bg-red-500/10 border border-red-500/20 mx-auto mb-4">
              <Trash2 size={20} className="text-red-400" />
            </div>
            <h3 className="text-sm font-semibold text-center mb-2" style={{ color: 'var(--text-primary)' }}>
              Supprimer «&nbsp;{deleting.name}&nbsp;» ?
            </h3>
            {deleting.children.length > 0 && (
              <p className="text-xs text-amber-500 text-center mb-3">
                ⚠️ {deleting.children.length} sous-catégorie(s) seront également supprimées.
              </p>
            )}
            <p className="text-xs text-center mb-6" style={{ color: 'var(--text-muted)' }}>Cette action est irréversible.</p>
            <div className="flex gap-3">
              <button onClick={() => setDeleting(null)}
                className="flex-1 py-2 text-xs rounded-xl border transition-colors"
                style={{ borderColor: 'var(--border)', color: 'var(--text-secondary)' }}
                onMouseEnter={e => (e.currentTarget.style.background = 'var(--bg-hover)')}
                onMouseLeave={e => (e.currentTarget.style.background = 'transparent')}>
                Annuler
              </button>
              <button onClick={() => deleteCat(deleting.id)} disabled={isDeleting}
                className="flex-1 py-2 text-xs rounded-xl font-medium
                           bg-red-500/20 text-red-400 border border-red-500/20 hover:bg-red-500/30 disabled:opacity-40 transition-colors">
                {isDeleting ? 'Suppression…' : 'Supprimer'}
              </button>
            </div>
          </div>
        </div>
      )}
    </div>
  )
}
