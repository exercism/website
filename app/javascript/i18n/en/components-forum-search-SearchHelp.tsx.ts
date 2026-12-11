// namespace: components/forum/search/SearchHelp.tsx
export default {
  title: 'Search tips',
  // {{or}} is the search's own "or", which stays in English.
  intro:
    'Put these in the search box, with or without words. Use “quotes” for a phrase, <code>{{or}}</code> for either word and <code>-word</code> to leave one out.',
  // The search filters in {{a}} to {{e}} stay in English.
  examples: {
    or2: '{{a}} or {{b}}',
    or3: '{{a}}, {{b}} or {{c}}',
    or5: '{{a}}, {{b}}, {{c}}, {{d}} or {{e}}',
  },
  meanings: {
    user: 'Posts by a user',
    started: 'Threads that a user started',
    category: 'A category, or a subcategory under its parent',
    track: 'A track, or threads about no track',
    exercise: 'An exercise',
    locale: 'A language, for Translation threads',
    status: 'Thread status',
    pinned: 'Pinned threads',
    where: 'Only titles, opening posts or replies',
    images: 'Posts with images',
    counts: 'Counts',
    dates:
      'A year, a month, a day or a number of days ago. {{after}} starts at the beginning of that period, and {{before}} stops there.',
    yours: 'Your own posts and threads (signed in)',
    order: 'The order of results',
  },
}
