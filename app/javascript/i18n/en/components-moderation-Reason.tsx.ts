// namespace: components/moderation/Reason.tsx
export default {
  source: {
    report: 'Report',
    classifier: 'Classifier',
    system: 'System',
  },
  reporterWithReason: '<profile>{{handle}}</profile>: {{reason}}',
  // For example: "4 reports, 1 dismissed"
  history: '{{reports}}, {{dismissed}}',
  reports_one: '{{formattedCount}} report',
  reports_other: '{{formattedCount}} reports',
  dismissed: '{{formattedCount}} dismissed',
  noneDismissed: 'none dismissed',
  verdicts: {
    spam: 'Spam',
    abuse: 'Abuse',
    inappropriate: 'Inappropriate',
    offtopic: 'Off-topic',
    flagged: 'Flagged',
  },
  // For example: "Spam, 93%"
  verdictWithScore: '{{verdict}}, {{percentage}}%',
}
