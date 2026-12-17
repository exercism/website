// i18n-key-prefix: communityVideo
// i18n-namespace: components/track/dig-deeper-components/community-videos
import React, { useState } from 'react'
import { Avatar, Icon } from '@/components/common'
import { CommunityVideoType } from '@/components/types'
import { CommunityVideoModal } from './CommunityVideoModal'
import { useAppTranslation } from '@/i18n/useAppTranslation'

export function CommunityVideo({
  video,
}: {
  video: CommunityVideoType
}): JSX.Element {
  const [isOpen, setIsOpen] = useState(false)
  const { t } = useAppTranslation(
    'components/track/dig-deeper-components/community-videos'
  )

  return (
    <div className="community-video">
      <button onClick={() => setIsOpen(true)} className="video-card">
        <img
          className="thumbnail"
          src={video.links.thumbnail}
          alt={t('communityVideo.thumbnail')}
        />
        <div className="info">
          <h5>{video.title}</h5>
          <div className="author">
            {video.author && (
              <Avatar src={video.author.avatarUrl} className="avatar" />
            )}
            <span>{video.author && video.author.name}</span>
          </div>
        </div>

        <Icon
          className="expand-icon"
          icon={'expand'}
          alt={t('communityVideo.seeVideo')}
        />
      </button>
      <CommunityVideoModal
        isOpen={isOpen}
        video={video}
        onClose={() => setIsOpen(false)}
      />
    </div>
  )
}

export function CommunityVideosFooter({
  onClick,
}: {
  onClick: () => void
}): JSX.Element {
  const { t } = useAppTranslation(
    'components/track/dig-deeper-components/community-videos'
  )
  return (
    <footer className="community-videos-footer">
      {t('communityVideoFooter.wantYourVideoFeatured')}{' '}
      <button onClick={onClick}>
        {t('communityVideoFooter.submitItHere')}
      </button>
      .
    </footer>
  )
}
