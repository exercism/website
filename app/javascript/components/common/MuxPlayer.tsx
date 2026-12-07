import React from 'react'
import MuxPlayerReact from '@mux/mux-player-react'
import { assembleClassNames } from '@/utils/assemble-classnames'
import { assetUrl } from '@/utils/assets'

/**
 * A Mux-hosted video, played inline. This is a web component around a native
 * <video>.
 */
export default function MuxPlayer({
  playbackId,
  title,
  poster,
  className,
}: {
  playbackId: string
  title: string
  /** An app/images path, served from our assets host. */
  poster: string
  className?: string
}): JSX.Element {
  return (
    <div className={assembleClassNames('c-mux-container', className)}>
      <MuxPlayerReact
        playbackId={playbackId}
        poster={assetUrl(poster)}
        streamType="on-demand"
        crossOrigin="anonymous"
        accentColor="#604FCD"
        metadata={{ video_title: title }}
      />
    </div>
  )
}
