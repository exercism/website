import React from 'react'
import type { ForumPost, ForumThread } from '@/components/forum/types'
import { excerptFromHtml } from '@/utils/forum/excerpt'
import { placeholderMarkedBy } from '@/utils/forum/placeholders'
import { userOrDeleted } from '@/utils/forum/users'
import { SolvedMark } from '../common/SolvedMark'
import { ArrowDownIcon } from '../icons'
import { PostLink } from './PostLink'
import styles from './AnswerBox.module.css'

interface AnswerBoxProps {
  thread: ForumThread
  // Undefined when the answer is on another page of the thread. The box then
  // only links to it.
  answer?: ForumPost
}

// Under the original post of a solved thread: who solved it and how the answer
// starts. The arrow's link covers the box, so all of it goes to the answer.
export function AnswerBox({ thread, answer }: AnswerBoxProps) {
  if (!thread.resolutionPost) {
    return null
  }
  const excerpt = answer ? excerptFromHtml(answer.contentHtml) : ''
  const markedBy = placeholderMarkedBy(thread)

  return (
    <aside className={styles.box}>
      <div className={styles.head}>
        <SolvedMark className={styles.mark} />
        <span>
          {answer ? (
            <>
              Solved by <strong>{userOrDeleted(answer.author).handle}</strong>
            </>
          ) : (
            'Solved'
          )}
        </span>
        <span className={styles.jump}>
          {markedBy && (
            <span className={styles.markedBy}>
              Marked as solved by {markedBy.handle}
            </span>
          )}
          <PostLink
            thread={thread}
            number={thread.resolutionPost.number}
            className={styles.link}
          >
            <span className="sr-only">Go to the answer</span>
            <ArrowDownIcon className={styles.arrow} />
          </PostLink>
        </span>
      </div>
      {excerpt && <p className={styles.excerpt}>{excerpt}</p>}
    </aside>
  )
}
