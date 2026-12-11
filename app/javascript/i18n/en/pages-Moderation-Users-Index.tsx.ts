// namespace: pages/Moderation/Users/Index.tsx
export default {
  heading: 'Naughty Users',
  intro:
    "Disabled users can't sign in, and everything they wrote is hidden from others. Stripe automatically disables accounts that attempt <cardTesting>card testing</cardTesting>.",
  disabledUsers: {
    heading: 'Disabled users',
    empty: 'Nobody is disabled.',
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
    confirmTitle: 'Disable {{handle}}?',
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
    title: 'Enable {{handle}}?',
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
