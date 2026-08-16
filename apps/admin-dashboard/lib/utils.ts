import { clsx, type ClassValue } from 'clsx';
import { twMerge } from 'tailwind-merge';
import { format, formatDistanceToNow, isValid } from 'date-fns';
import { fr } from 'date-fns/locale';

export function cn(...inputs: ClassValue[]) {
  return twMerge(clsx(inputs));
}

export function formatCurrency(amount: number): string {
  return new Intl.NumberFormat('fr-TG', {
    style: 'currency', currency: 'XOF', minimumFractionDigits: 0,
  }).format(amount);
}

export function formatDate(dateString: string | null | undefined): string {
  if (!dateString) return '-';

  // On remplace l'espace par 'T' pour respecter la norme ISO
  // "2026-06-04 06:54:34..." devient "2026-06-04T06:54:34..."
  const isoFormattedString = dateString.replace(' ', 'T');
  
  const dateParsed = new Date(isoFormattedString);

  // Sécurité anti-crash
  if (!isValid(dateParsed)) {
    console.warn(`Format de date toujours illisible : "${dateString}"`);
    return '-';
  }

  return format(dateParsed, 'dd MMM yyyy', { locale: fr });
}

export function formatDateTime(date: string): string {
  return format(new Date(date), 'dd MMM yyyy à HH:mm', { locale: fr });
}

export function timeAgo(date: string): string {
  return formatDistanceToNow(new Date(date), { addSuffix: true, locale: fr });
}

export function truncate(text: string, length = 50): string {
  return text.length > length ? text.slice(0, length) + '…' : text;
}

export function getInitials(name: string): string {
  return name.split(' ').map(w => w[0]).join('').toUpperCase().slice(0, 2);
}