import React, { useCallback, useEffect, useRef, useState } from 'react'
import { Link, router } from '@inertiajs/react'
import { Avatar } from '@/components/common/Avatar'
import { useConversationRequest } from '@/hooks/conversations/use-conversation-request'
import { MarkdownEditor } from '../forum/composer/MarkdownEditor'
import { MarkdownPreview } from '../forum/composer/MarkdownPreview'
import { joinNames } from '@/utils/conversations/join-names'
import { fetchJSON } from '@/utils/fetch-json'
import type {
  ConversationSummary,
  ConversationUser,
  ConversationsCopy,
  ConversationsLinks,
} from './types'
import { PrivateMessagesIcon } from './PrivateMessagesIcon'
import styles from './Conversations.module.css'

// The search waits for a pause in typing before it asks the server.
const SEARCH_DELAY = 250
// The notice about an existing conversation waits until the person has
// stopped choosing people, so it doesn't flash up between names.
const EXISTING_DELAY = 500

// The form that the page's New conversation button opens: a search by handle
// for the people to message, and the first message. If these people already
// have a conversation, the message goes into it, and the page opens it.
export function NewConversationForm({
  copy,
  links,
  isAdmin,
  conversations,
  onClose,
}: {
  copy: ConversationsCopy
  links: ConversationsLinks
  isAdmin: boolean
  // The viewer's conversations, to find one with the chosen people.
  conversations: ConversationSummary[]
  onClose: () => void
}): JSX.Element {
  const text = copy.newConversation
  const [people, setPeople] = useState<ConversationUser[]>([])
  const [query, setQuery] = useState('')
  const [content, setContent] = useState('')
  const existing = useExistingConversation(people, query, conversations)
  // The preview renders with the messages' rules, so it matches the message
  // once it is sent.
  const renderPreview = useCallback(
    async (markdown: string) => {
      const { html } = await fetchJSON<{ html: string }>(links.preview, {
        method: 'POST',
        body: JSON.stringify({ content_markdown: markdown }),
      })
      return html
    },
    [links.preview]
  )
  const { isSending, error, send } = useConversationRequest(copy.error)

  const canStart = people.length > 0 && content.trim() !== '' && !isSending

  const start = async () => {
    if (!canStart) return

    const response = await send<{ conversation: { links: { self: string } } }>(
      links.create,
      'POST',
      {
        handles: people.map((person) => person.handle),
        content_markdown: content,
      }
    )
    if (response) router.visit(response.conversation.links.self)
  }

  return (
    <form
      className={styles.newConversation}
      onSubmit={(event) => {
        event.preventDefault()
        start()
      }}
    >
      {/* The title, with who can be messaged close under it. */}
      <header className={styles.newConversationHeader}>
        <h2 id="new-conversation-title">{text.title}</h2>
        <p className={styles.hint}>
          {isAdmin ? text.whoAdmin : text.whoSuperTrusted}
        </p>
      </header>

      <PersonSearch
        copy={copy}
        url={links.recipients}
        query={query}
        onQueryChange={setQuery}
        chosen={people}
        onChoose={(person) => setPeople([...people, person])}
        onRemove={(handle) =>
          setPeople(people.filter((person) => person.handle !== handle))
        }
      />

      {existing ? (
        <ExistingConversationNotice
          copy={copy}
          conversation={existing}
          onOpen={onClose}
        />
      ) : null}

      {/* The forum reply box's editor, with the text and its preview side by
          side. */}
      <div className={styles.composer}>
        <MarkdownEditor
          label={text.messageLabel}
          value={content}
          placeholder={text.messagePlaceholder}
          onChange={setContent}
          onSubmit={start}
          preview={
            <MarkdownPreview
              markdown={content}
              renderMarkdown={renderPreview}
            />
          }
        />
      </div>

      {error ? <p className={styles.error}>{error}</p> : null}

      {/* Cancel, then the main button at the end, as in the forum's dialogs. */}
      <div className={`${styles.actions} ${styles.dialogButtons}`}>
        <button type="button" className="btn-default btn-s" onClick={onClose}>
          {copy.cancel}
        </button>
        <button
          type="submit"
          className="btn-primary btn-s"
          disabled={!canStart}
        >
          {text.start}
        </button>
      </div>
    </form>
  )
}

// The viewer's conversation with exactly the chosen people, no more and no
// fewer, once they have stopped choosing for a moment.
function useExistingConversation(
  people: ConversationUser[],
  query: string,
  conversations: ConversationSummary[]
): ConversationSummary | null {
  const [existing, setExisting] = useState<ConversationSummary | null>(null)

  useEffect(() => {
    setExisting(null)
    // Text in the search box means another name is on its way.
    if (people.length === 0 || query.trim() !== '') return

    const key = handlesKey(people)
    const timer = setTimeout(() => {
      setExisting(
        conversations.find(
          (conversation) => handlesKey(conversation.people) === key
        ) ?? null
      )
    }, EXISTING_DELAY)
    return () => clearTimeout(timer)
  }, [people, query, conversations])

  return existing
}

const handlesKey = (people: ConversationUser[]) =>
  people
    .map((person) => person.handle)
    .sort()
    .join(',')

// Conversation::Start adds the message to the existing conversation, so this
// says so, and offers to go there instead.
function ExistingConversationNotice({
  copy,
  conversation,
  onOpen,
}: {
  copy: ConversationsCopy
  conversation: ConversationSummary
  onOpen: () => void
}): JSX.Element {
  const text = copy.newConversation
  const names = joinNames(
    conversation.people.map((person) => person.handle),
    copy.and
  )
  const [before, after = ''] = text.existingConversation
    .replace('%{handles}', names)
    .split('%{link}')

  return (
    <div className={styles.existingConversation} role="status">
      <PrivateMessagesIcon />
      <p>
        {before}
        {/* The modal closes, because the messages pages keep their layout
            between visits. */}
        <Link href={conversation.links.self} onClick={onOpen}>
          {text.existingConversationLink}
        </Link>
        {after}
      </p>
    </div>
  )
}

function PersonSearch({
  copy,
  url,
  query,
  onQueryChange,
  chosen,
  onChoose,
  onRemove,
}: {
  copy: ConversationsCopy
  url: string
  query: string
  onQueryChange: (query: string) => void
  chosen: ConversationUser[]
  onChoose: (person: ConversationUser) => void
  onRemove: (handle: string) => void
}): JSX.Element {
  const text = copy.newConversation
  const [results, setResults] = useState<ConversationUser[] | null>(null)
  // The suggestions close when focus leaves the search, or on Escape, so they
  // don't cover the message box.
  const [isOpen, setIsOpen] = useState(false)
  const field = useRef<HTMLDivElement>(null)
  const { send } = useConversationRequest(copy.error)

  useEffect(() => {
    if (query.trim() === '') {
      setResults(null)
      return
    }

    let current = true
    const timer = setTimeout(async () => {
      const search = `${url}?${new URLSearchParams({ q: query.trim() })}`
      const response = await send<{ users: ConversationUser[] }>(search, 'GET')
      if (current) setResults(response ? response.users : [])
    }, SEARCH_DELAY)

    return () => {
      current = false
      clearTimeout(timer)
    }
  }, [query, url, send])

  const chosenHandles = chosen.map((person) => person.handle)
  const choices = (results || []).filter(
    (person) => !chosenHandles.includes(person.handle)
  )

  const showsNoMatches = results !== null && choices.length === 0

  return (
    <div className={styles.search}>
      <label htmlFor="new-conversation-search">{text.searchLabel}</label>
      {/* The suggestions float over the form below. */}
      <div
        className={styles.searchField}
        ref={field}
        onBlur={(event) => {
          if (!field.current?.contains(event.relatedTarget as Node | null))
            setIsOpen(false)
        }}
      >
        {/* The chosen people are bubbles inside the box, before the text, as
          the forum's search filters are. */}
        <div className={styles.peopleBox}>
          {chosen.length > 0 ? (
            <ul className={styles.chosen}>
              {chosen.map((person) => (
                <li key={person.handle}>
                  <Avatar src={person.avatarUrl} handle={person.handle} />
                  {person.handle}
                  <button
                    type="button"
                    aria-label={text.removePerson.replace(
                      '%{handle}',
                      person.handle
                    )}
                    onClick={() => onRemove(person.handle)}
                  >
                    ×
                  </button>
                </li>
              ))}
            </ul>
          ) : null}
          <input
            id="new-conversation-search"
            className={styles.peopleInput}
            type="search"
            value={query}
            placeholder={chosen.length > 0 ? '' : text.searchPlaceholder}
            autoComplete="off"
            spellCheck={false}
            onFocus={() => setIsOpen(true)}
            onChange={(event) => {
              onQueryChange(event.target.value)
              setIsOpen(true)
            }}
            onKeyDown={(event) => {
              if (event.key === 'Escape' && isOpen && query !== '') {
                // Closes the suggestions, and leaves the modal open.
                event.stopPropagation()
                setIsOpen(false)
              }
              // Backspace in an empty box removes the last person.
              if (
                event.key === 'Backspace' &&
                query === '' &&
                chosen.length > 0
              ) {
                onRemove(chosen[chosen.length - 1].handle)
              }
            }}
          />
        </div>

        {isOpen && showsNoMatches ? (
          <p className={`${styles.results} ${styles.noResults}`}>
            {text.noMatches}
          </p>
        ) : null}
        {isOpen && choices.length > 0 ? (
          <ul className={styles.results}>
            {choices.map((person) => (
              <li key={person.handle}>
                <button
                  type="button"
                  // Keeps focus in the search, so the suggestions don't
                  // close before the click lands.
                  onMouseDown={(event) => event.preventDefault()}
                  onClick={() => {
                    onChoose(person)
                    onQueryChange('')
                    document.getElementById('new-conversation-search')?.focus()
                  }}
                >
                  <Avatar src={person.avatarUrl} handle={person.handle} />
                  <span>{person.handle}</span>
                  <span className={styles.name}>{person.name}</span>
                </button>
              </li>
            ))}
          </ul>
        ) : null}
      </div>
    </div>
  )
}
