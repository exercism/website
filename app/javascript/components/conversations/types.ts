// The props the messages pages get from Rails (see app/inertia/conversations).

export type ConversationUser = {
  handle: string
  name: string
  avatarUrl: string
  flair: string | null
  profileUrl: string | null
}

export type ConversationSummary = {
  id: number
  people: ConversationUser[]
  latestMessage: { authorHandle: string; excerpt: string } | null
  lastMessageAt: string | null
  messageCount: number
  unreadCount: number
  isMuted: boolean
  links: { self: string }
}

export type ConversationMessage = {
  id: number
  author: ConversationUser
  // Only the viewer's own messages have their markdown, for editing.
  contentMarkdown: string | null
  contentHtml: string
  createdAt: string
  editedAt: string | null
  isOwn: boolean
  links: { self: string } | null
}

export type Conversation = {
  id: number
  people: ConversationUser[]
  isMuted: boolean
  // All its messages, though the page has only some of them.
  messageCount: number
  // The author and time of its first message.
  starter: { author: ConversationUser; createdAt: string } | null
  // messages is where the page asks for more messages, and where a reply goes.
  links: { index: string; messages: string; mute: string; reading: string }
}

// The links the messages pages share (see Inertia::Conversations::Page).
export type ConversationsLinks = {
  conversations: string
  create: string
  existing: string
  recipients: string
}

// Every string on the messages pages, translated by Rails
// (conversations.copy in config/locales/views/conversations/en.yml).
export type ConversationsCopy = {
  title: string
  // The search above the list.
  searchLabel: string
  searchNoMatches: string
  clearSearch: string
  // Above the messages, and over them once the reader scrolls up.
  loadEarlier: string
  loadingEarlier: string
  jumpToLatest: string
  jumpToTop: string
  newCount: string
  // "%{count} messages", on the count in the list.
  messageCount: string
  messageCountOne: string
  backToList: string
  // The empty state's title, and its text for people who can or can't start a
  // conversation.
  empty: string
  emptyText: string
  emptyTextCanStart: string
  unread: string
  muted: string
  mute: string
  unmute: string
  mutedExplanation: string
  unmutedExplanation: string
  // "Started by %{handle}", before when.
  startedBy: string
  conversationWith: string
  youInList: string
  and: string
  andOthers: string
  you: string
  newMessages: string
  noMessages: string
  edited: string
  edit: string
  delete: string
  save: string
  cancel: string
  deleteMessage: { title: string; description: string; button: string }
  replyLabel: string
  replyPlaceholder: string
  send: string
  sendHint: string
  saveHint: string
  discardReply: {
    title: string
    description: string
    keep: string
    discard: string
  }
  error: string
  newConversation: {
    button: string
    buttonShort: string
    cannotStart: string
    title: string
    whoAdmin: string
    whoSuperTrusted: string
    searchLabel: string
    searchPlaceholder: string
    noMatches: string
    removePerson: string
    messageLabel: string
    messagePlaceholder: string
    start: string
    // "You already have a conversation with %{handles}. ... %{link} ...",
    // with existingConversationLink as the link's text.
    existingConversation: string
    existingConversationLink: string
  }
}
