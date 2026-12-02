import React from 'react'
import { fromNow } from '@/utils/date'
import {
  SiteUpdate as SiteUpdateProps,
  SiteUpdateContext,
} from '@/components/types'
import { Avatar } from '../Avatar'
import { SiteUpdateIcon } from './SiteUpdateIcon'
import { ExpandedInfo } from './ExpandedInfo'

export const SiteUpdate = ({
  update,
  context,
}: {
  update: SiteUpdateProps
  context: SiteUpdateContext
}): JSX.Element => {
  return (
    <div className="c-site-update">
      <SiteUpdateIcon
        icon={update.icon}
        context={update.expanded ? 'track' : context}
        track={update.track}
      />
      <div className="content">
        <div className="standard">
          <div className="info">
            <div
              className="desc"
              dangerouslySetInnerHTML={{ __html: update.text }}
            />
            <time dateTime={update.publishedAt}>
              {fromNow(update.publishedAt, true)}
            </time>
          </div>
          {!update.expanded && <Makers makers={update.makers} />}
        </div>
        {update.expanded ? (
          <ExpandedInfo
            icon={update.icon}
            track={update.track}
            expanded={update.expanded}
            pullRequest={update.pullRequest}
            conceptWidget={update.conceptWidget}
            exerciseWidget={update.exerciseWidget}
          />
        ) : null}
      </div>
    </div>
  )
}

/* Past this many circles the row is too wide for a phone, so the last
   circle becomes a count of the makers who aren't shown. */
const MAX_FACES = 8

const Makers = ({
  makers,
}: {
  makers: SiteUpdateProps['makers']
}): JSX.Element => {
  const shown =
    makers.length > MAX_FACES ? makers.slice(0, MAX_FACES - 1) : makers
  const hidden = makers.length - shown.length

  return (
    <div className="c-faces --static">
      {shown.map((maker) => (
        <Avatar
          key={maker.handle}
          src={maker.avatarUrl}
          handle={maker.handle}
          className="face"
        />
      ))}
      {hidden > 0 && <div className="counter">+{hidden}</div>}
    </div>
  )
}
