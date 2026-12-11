import React, { useEffect, useState } from 'react'
import type { ForumPost, ForumThreadRef } from '@/components/forum/types'
import { copyToClipboard } from '@/utils/copyToClipboard'
import { threadPath } from '@/utils/forum/urls'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import { CheckIcon, LinkIcon } from '../icons'
import { ActionTip } from '../common/ActionTip'
import styles from './PostActions.module.css'

const COPIED_MS = 1800

// Copies the post's URL. Once it is copied, the button turns into a green tick
// for a moment, with "Link copied!" above it.
export function CopyLinkButton({
  post,
  thread,
}: {
  post: ForumPost
  thread: ForumThreadRef
}) {
  const { t } = useAppTranslation('components/forum/post/CopyLinkButton.tsx')
  const [copied, setCopied] = useState(false)

  useEffect(() => {
    if (!copied) {
      return
    }
    const timer = setTimeout(() => setCopied(false), COPIED_MS)
    return () => clearTimeout(timer)
  }, [copied])

  const copy = async () => {
    const url = `${window.location.origin}${threadPath(thread, post.number)}`
    if (await copyToClipboard(url)) {
      setCopied(true)
    }
  }

  return (
    <ActionTip label={t('copyLink')} disabled={copied}>
      <button
        type="button"
        className={`${styles.action} ${styles.iconOnly} ${styles.copy} ${
          copied ? styles.copied : ''
        }`}
        aria-label={t('copyLinkToPost')}
        onClick={copy}
      >
        {copied ? (
          <CheckIcon className={styles.icon} />
        ) : (
          <LinkIcon className={styles.icon} />
        )}
        <span role="status" className={copied ? styles.copiedTip : undefined}>
          {copied && t('linkCopied')}
        </span>
      </button>
    </ActionTip>
  )
}
