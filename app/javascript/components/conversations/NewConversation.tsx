import React, { useEffect, useState } from 'react'
import { router } from '@inertiajs/react'
import { Avatar } from '@/components/common/Avatar'
import { useConversationRequest } from '@/hooks/conversations/use-conversation-request'
import { MarkdownEditor } from '../forum/composer/MarkdownEditor'
import { MarkdownPreview } from '../forum/composer/MarkdownPreview'
import type { ConversationUser, ConversationsCopy } from './types'
import styles from './Conversations.module.css'

// The search waits for a pause in typing before it asks the server.
const SEARCH_DELAY = 250

type Links = { create: string; recipients: string }

// The form that the page's New conversation button opens: a search by handle
// for the people to message, and the first message. If these people already
// have a conversation, the message goes into it, and the page opens it.
export function NewConversationForm({
  copy,
  links,
  isAdmin,
  onCancel,
}: {
  copy: ConversationsCopy
  links: Links
  isAdmin: boolean
  onCancel: () => void
}): JSX.Element {
  const text = copy.newConversation
  const [people, setPeople] = useState<ConversationUser[]>([])
  const [content, setContent] = useState('')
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
      <h2 id="new-conversation-title">{text.title}</h2>
      <p className={styles.hint}>
        {isAdmin ? text.whoAdmin : text.whoSuperTrusted}
      </p>

      <PersonSearch
        copy={copy}
        url={links.recipients}
        chosen={people}
        onChoose={(person) => setPeople([...people, person])}
        onRemove={(handle) =>
          setPeople(people.filter((person) => person.handle !== handle))
        }
      />

      {/* The forum reply box's editor, with the text and its preview side by
          side. */}
      <div className={styles.composer}>
        <MarkdownEditor
          label={text.messageLabel}
          value={content}
          placeholder={text.messagePlaceholder}
          onChange={setContent}
          onSubmit={start}
          preview={<MarkdownPreview markdown={content} />}
        />
      </div>

      {error ? <p className={styles.error}>{error}</p> : null}

      {/* Cancel, then the main button at the end, as in the forum's dialogs. */}
      <div className={`${styles.actions} ${styles.dialogButtons}`}>
        <button type="button" className="btn-default btn-s" onClick={onCancel}>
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

function PersonSearch({
  copy,
  url,
  chosen,
  onChoose,
  onRemove,
}: {
  copy: ConversationsCopy
  url: string
  chosen: ConversationUser[]
  onChoose: (person: ConversationUser) => void
  onRemove: (handle: string) => void
}): JSX.Element {
  const text = copy.newConversation
  const [query, setQuery] = useState('')
  const [results, setResults] = useState<ConversationUser[] | null>(null)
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

  return (
    <div className={styles.search}>
      <label htmlFor="new-conversation-search">{text.searchLabel}</label>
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
          onChange={(event) => setQuery(event.target.value)}
          onKeyDown={(event) => {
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

      {results !== null && choices.length === 0 ? (
        <p className={styles.hint}>{text.noMatches}</p>
      ) : null}
      {choices.length > 0 ? (
        <ul className={styles.results}>
          {choices.map((person) => (
            <li key={person.handle}>
              <button
                type="button"
                onClick={() => {
                  onChoose(person)
                  setQuery('')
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
  )
}
