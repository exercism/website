// namespace: pages/Moderation/Users/Index.tsx
export default {
  heading: 'Naughty Users',
  intro:
    "Disabled users can't sign in, and everything they wrote is hidden from others. Stripe automatically disables accounts that attempt <cardTesting>card testing</cardTesting>.",
  disabledUsers: {
    heading: 'Disabled users',
    empty: 'Nobody is disabled.',
    noMatches: 'No disabled users match your search.',
  },
  search: {
    label: 'Search disabled users by handle or name',
    placeholder: 'Search by handle or name',
    submit: 'Search',
  },
  recentActions: {
    heading: 'Recent actions',
    empty: 'No actions yet.',
    when: 'When',
    by: 'By',
    action: 'Action',
    user: 'User',
    reason: 'Reason',
  },
  disableForm: {
    heading: 'Disable a user',
    handle: 'Handle',
    handlePlaceholder: 'Their Exercism handle',
    reason: 'Reason (optional)',
    submit: 'Disable',
    confirmTitle: 'Disable this user?',
    confirmDescription:
      "They won't be able to sign in, and everything they wrote will be hidden.",
  },
  table: {
    handle: 'Handle',
    name: 'Name',
    lastAction: 'Last action',
  },
  enable: {
    label: 'Enable',
    title: 'Enable this user?',
    description:
      'They will be able to sign in again, and what they wrote will show again.',
  },
  pagination: {
    label: 'Pages of disabled users',
    previous: 'Previous',
    next: 'Next',
    pageOf: 'Page {{current}} of {{total}}',
  },
}
