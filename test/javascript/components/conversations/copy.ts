import type {
  ConversationUser,
  ConversationsCopy,
} from '@/components/conversations/types'

// The English copy, as Rails passes it to the messages pages.
export const copy: ConversationsCopy = {
  title: 'Your Private Messages',
  backToList: 'All conversations',
  searchLabel: 'Search conversations',
  searchNoMatches: 'No matches found',
  clearSearch: 'Clear the search',
  loadEarlier: 'Load earlier messages',
  loadingEarlier: 'Loading earlier messages…',
  jumpToLatest: 'Jump to latest',
  jumpToTop: 'Jump to top',
  newCount: '%{count} new',
  messageCount: '%{count} messages',
  messageCountOne: '%{count} message',
  empty: 'No messages yet',
  emptyText:
    'When someone sends you a message, your conversation with them will show here.',
  emptyTextCanStart:
    'Start a conversation with New conversation, or wait for someone to message you.',
  unread: 'Unread messages',
  muted: 'Muted',
  mute: 'Mute',
  unmute: 'Unmute',
  mutedExplanation: "You won't get emails about this conversation.",
  unmutedExplanation:
    "You'll get emails about new messages in this conversation.",
  startedBy: 'Started by %{handle}',
  conversationWith: 'Conversation between',
  youInList: 'you',
  and: 'and',
  andOthers: 'and %{count} others',
  you: 'You',
  newMessages: 'New messages',
  noMessages: 'There are no messages in this conversation.',
  edited: 'edited',
  edit: 'Edit',
  delete: 'Delete',
  save: 'Save',
  cancel: 'Cancel',
  deleteMessage: {
    title: 'Delete this message?',
    description: 'It will be deleted for everyone in the conversation.',
    button: 'Delete message',
  },
  replyLabel: 'Your reply',
  replyPlaceholder: 'Write a reply.',
  send: 'Send',
  discardReply: {
    title: 'Discard your reply?',
    description: "What you've written will be lost.",
    keep: 'Keep writing',
    discard: 'Discard',
  },
  sendHint: 'Press Ctrl+Enter to send.',
  saveHint: 'Press Ctrl+Enter or ⌘+Enter to save.',
  error: "That didn't work. Please try again.",
  newConversation: {
    button: 'Start new conversation',
    buttonShort: 'Start new',
    cannotStart:
      "For everyone's safety, only high‑trust users can start conversations.",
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
    existingConversation:
      'You already have a conversation with %{handles}. Your message will be added to that conversation. %{link} to go to that conversation instead.',
    existingConversationLink: 'Click here',
  },
}

export const person = (handle: string): ConversationUser => ({
  handle,
  name: handle.toUpperCase(),
  avatarUrl: `https://example.com/${handle}.png`,
  flair: null,
  profileUrl: null,
})
