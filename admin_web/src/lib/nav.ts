import type { IconName } from '@/components/ui/icon';

export interface NavItem {
  href: string;
  label: string;
  shortLabel: string;
  description: string;
  icon: IconName;
}

export const NAV_ITEMS: NavItem[] = [
  {
    href: '/dispatch',
    label: 'Dispatch Radar',
    shortLabel: 'Dispatch',
    description: 'Live parcels, captains and reassignment',
    icon: 'radar',
  },
  {
    href: '/captains',
    label: 'Captain KYC',
    shortLabel: 'Captains',
    description: 'Identity and vehicle verification queue',
    icon: 'shield',
  },
  {
    href: '/pricing',
    label: 'Corridor Pricing',
    shortLabel: 'Pricing',
    description: 'Base fares, per-km rates and surge',
    icon: 'tag',
  },
  {
    href: '/finance',
    label: 'Wallet Ledger',
    shortLabel: 'Finance',
    description: 'Commission, COD float and payouts',
    icon: 'wallet',
  },
  {
    href: '/safety',
    label: 'Safety Center',
    shortLabel: 'Safety',
    description: 'Disputes, SOS and photo evidence',
    icon: 'siren',
  },
];

export function findNavItem(pathname: string): NavItem {
  return (
    NAV_ITEMS.find(
      (item) => pathname === item.href || pathname.startsWith(`${item.href}/`),
    ) ?? NAV_ITEMS[0]
  );
}
