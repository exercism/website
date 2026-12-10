import React, {
  useEffect,
  useLayoutEffect,
  useRef,
  useState,
  type ReactNode,
} from 'react'
import theme from '../forum/layout/ForumTheme.module.css'
import { Modal } from '@/components/modals/Modal'
import { CloseIcon, PencilIcon, SearchIcon } from '../forum/icons'
import { ConversationList } from './ConversationList'
import { ActionTip } from '../forum/common/ActionTip'
import { PrivateMessagesIcon } from './PrivateMessagesIcon'
import { NewConversationForm } from './NewConversation'
import { LoadingSpinner } from '../forum/common/LoadingSpinner'
import type { ConversationList as List } from '@/hooks/conversations/use-conversation-list'
import type {
  ConversationSummary,
  ConversationsCopy,
  ConversationsLinks,
} from './types'
import styles from './Conversations.module.css'

// The props both messages pages get (see Inertia::Conversations::Page).
export type MessagesListProps = {
  copy: ConversationsCopy
  // The first page of them.
  conversations: ConversationSummary[]
  hasMoreConversations: boolean
  // Admins, maintainers, supermentors and moderators can start conversations.
  canStart: boolean
  isAdmin: boolean
  links: ConversationsLinks
}

/**
 * The messages pages: the title, Start new conversation, the search and the
 * conversations on the left, and the open one on the right. The page scrolls
 * the open conversation, and the list stays in place with its own scrollbar.
 * The list loads more conversations as the reader reaches its end. Start new
 * conversation opens its form in a modal. A phone shows one side at a time:
 * the list on its own page, and the conversation on its.
 */
export function MessagesLayout({
  copy,
  list,
  canStart,
  isAdmin,
  links,
  currentId,
  children,
}: Pick<MessagesListProps, 'copy' | 'canStart' | 'isAdmin' | 'links'> & {
  list: List
  // The open conversation, if there is one.
  currentId?: number
  // The right side.
  children: ReactNode
}): JSX.Element {
  const { conversations } = list
  const [isStarting, setIsStarting] = useState(false)
  // Narrows the list to conversations with these words in a person's handle
  // or name, or in the latest message. It searches the conversations loaded
  // so far.
  const [search, setSearch] = useState('')
  const words = search.toLowerCase().split(/\s+/).filter(Boolean)
  const shown = conversations.filter((conversation) => {
    const text = [
      ...conversation.people.flatMap(({ handle, name }) => [handle, name]),
      conversation.latestMessage?.excerpt ?? '',
    ]
      .join(' ')
      .toLowerCase()
    return words.every((word) => text.includes(word))
  })
  const showsRight = currentId !== undefined

  // The site's menu stays at the top of the screen, and the list and the
  // conversation's header stick below it, so they need its height. It
  // changes with the announcement bar and the screen's width.
  const page = useRef<HTMLDivElement>(null)
  useLayoutEffect(() => {
    const header = document.getElementById('site-header')
    const element = page.current
    if (!header || !element || typeof ResizeObserver === 'undefined') return
    const measure = () =>
      element.style.setProperty(
        '--site-header-height',
        `${header.offsetHeight}px`
      )
    measure()
    const observer = new ResizeObserver(measure)
    observer.observe(header)
    return () => observer.disconnect()
  }, [])

  return (
    // The forum's palette, so messages look like its posts. The page has no
    // footer, like the editor.
    <div className={`${styles.page} ${theme.theme}`} ref={page}>
      <div
        className={`lg-container ${styles.sides} ${
          showsRight ? styles.showsRight : ''
        }`}
      >
        <nav className={styles.left} aria-label={copy.title}>
          {/* The title, with Start new conversation at its end. */}
          <div className={styles.leftHeader}>
            <h1 className={styles.title}>
              <PrivateMessagesIcon />
              {copy.title}
            </h1>
            {canStart ? (
              <button
                type="button"
                className={`btn-primary btn-s ${styles.newButton}`}
                aria-label={copy.newConversation.button}
                onClick={() => setIsStarting(true)}
              >
                <PencilIcon className={styles.newIcon} />
                {copy.newConversation.buttonShort}
              </button>
            ) : (
              // Shown greyed out, with why on hover. aria-disabled keeps it
              // focusable and hoverable, so the tooltip still shows.
              <ActionTip
                label={copy.newConversation.cannotStart}
                className={styles.cannotStartTip}
                placement="bottom"
              >
                <button
                  type="button"
                  className={`btn-primary btn-s --disabled ${styles.newButton} ${styles.newButtonDisabled}`}
                  aria-disabled="true"
                  aria-label={`${copy.newConversation.button}. ${copy.newConversation.cannotStart}`}
                >
                  <PencilIcon className={styles.newIcon} />
                  {copy.newConversation.buttonShort}
                </button>
              </ActionTip>
            )}
          </div>
          {conversations.length > 0 ? (
            <div className={styles.searchBox}>
              <SearchIcon className={styles.searchIcon} />
              <label htmlFor="conversations-search" className="sr-only">
                {copy.searchLabel}
              </label>
              <input
                id="conversations-search"
                type="search"
                placeholder={copy.searchLabel}
                autoComplete="off"
                value={search}
                onChange={(event) => setSearch(event.target.value)}
              />
              {search !== '' ? (
                <button
                  type="button"
                  className={styles.clearSearch}
                  aria-label={copy.clearSearch}
                  title={copy.clearSearch}
                  onClick={() => setSearch('')}
                >
                  <CloseIcon />
                </button>
              ) : null}
            </div>
          ) : null}
          {/* The list scrolls on its own. */}
          <div className={styles.listScroll}>
            {conversations.length > 0 && shown.length === 0 ? (
              <p className={styles.noMatches} role="status">
                {copy.searchNoMatches}
              </p>
            ) : null}
            {shown.length > 0 || conversations.length === 0 ? (
              <ConversationList
                conversations={shown}
                copy={copy}
                canStart={canStart}
                currentId={currentId}
              />
            ) : null}
            {list.hasMore ? (
              <LoadMore
                isLoading={list.isLoadingMore}
                label={copy.title}
                onReach={list.loadMore}
              />
            ) : null}
          </div>
        </nav>
        <div className={styles.right}>{children}</div>
      </div>
      {/* Over the page, in the forum's dialog style, so the open conversation
          stays where it is. */}
      <Modal
        open={isStarting}
        onClose={() => setIsStarting(false)}
        className={styles.modalOverlay}
        ReactModalClassName={`${styles.modal} ${theme.theme}`}
        aria={{ labelledby: 'new-conversation-title' }}
      >
        <NewConversationForm
          copy={copy}
          links={links}
          isAdmin={isAdmin}
          onClose={() => setIsStarting(false)}
        />
      </Modal>
    </div>
  )
}

// At the end of the list. Scrolling it into view loads the next page.
function LoadMore({
  isLoading,
  label,
  onReach,
}: {
  isLoading: boolean
  label: string
  onReach: () => void
}): JSX.Element {
  const sentinel = useRef<HTMLDivElement>(null)
  const reach = useRef(onReach)
  reach.current = onReach

  // Made again after each load, so that a sentinel still in view loads the
  // page after.
  useEffect(() => {
    const element = sentinel.current
    if (!element || isLoading || typeof IntersectionObserver === 'undefined')
      return
    const observer = new IntersectionObserver(
      ([entry]) => entry.isIntersecting && reach.current()
    )
    observer.observe(element)
    return () => observer.disconnect()
  }, [isLoading])

  return (
    <div ref={sentinel} className={styles.loadMore}>
      {isLoading ? <LoadingSpinner label={label} /> : null}
    </div>
  )
}
