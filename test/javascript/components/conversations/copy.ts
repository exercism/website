import type {
  ConversationUser,
  ConversationsCopy,
} from '@/components/conversations/types'

// The English copy, as Rails passes it to the messages pages.
export const copy: ConversationsCopy = {
  title: 'Messages',
  backToList: 'All conversations',
  empty: "You don't have any conversations yet.",
  unread: 'Unread messages',
  muted: 'Muted',
  mute: 'Mute',
  unmute: 'Unmute',
  mutedExplanation: "You won't get emails about this conversation.",
  you: 'You',
  newMessages: 'New messages',
  noMessages: 'There are no messages in this conversation.',
  edited: 'edited',
  edit: 'Edit',
  delete: 'Delete',
  save: 'Save',
  cancel: 'Cancel',
  confirmDelete: 'Delete this message?',
  replyLabel: 'Your reply',
  replyPlaceholder: 'Write a reply.',
  send: 'Send',
  sendHint: 'Press Ctrl+Enter to send.',
  error: "That didn't work. Please try again.",
  newConversation: {
    button: 'New conversation',
    title: 'New conversation',
    whoAdmin: 'You can message anyone on Exercism.',
    whoSuperTrusted:
      'You can message maintainers, supermentors and moderators.',
    searchLabel: 'Who do you want to message?',
    searchPlaceholder: 'Search by handle',
    noMatches: 'Nobody you can message has a handle starting with that.',
    removePerson: 'Remove %{handle}',
    messageLabel: 'Message',
    messagePlaceholder: 'Write your message.',
    start: 'Start conversation',
  },
}

export const person = (handle: string): ConversationUser => ({
  handle,
  name: handle.toUpperCase(),
  avatarUrl: `https://example.com/${handle}.png`,
  flair: null,
  profileUrl: null,
})
