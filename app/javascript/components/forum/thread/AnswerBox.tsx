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
  number: number
  // Undefined when the answer is on another page of the thread. The box then
  // only links to it.
  answer?: ForumPost
}

// Under the original post of a solved thread: who solved it and how the answer
// starts. The whole box is a link to the answer.
export function AnswerBox({ thread, number, answer }: AnswerBoxProps) {
  const excerpt = answer ? excerptFromHtml(answer.contentHTML) : ''
  const markedBy = placeholderMarkedBy(thread)

  return (
    <aside className={styles.box}>
      <div className={styles.head}>
        <SolvedMark className={styles.mark} />
        <span>
          {answer ? 'Solved by ' : 'Solved. '}
          <PostLink thread={thread} number={number} className={styles.link}>
            {answer ? userOrDeleted(answer.author).handle : 'Go to the answer'}
          </PostLink>
        </span>
        {markedBy && (
          <span className={styles.markedBy}>
            Marked as solved by{' '}
            <PostLink thread={thread} number={1}>
              {markedBy.handle}
            </PostLink>
          </span>
        )}
        <ArrowDownIcon className={styles.arrow} />
      </div>
      {excerpt && <p className={styles.excerpt}>{excerpt}</p>}
    </aside>
  )
}
