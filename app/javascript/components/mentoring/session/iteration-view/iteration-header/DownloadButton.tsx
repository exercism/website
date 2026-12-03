// i18n-key-prefix: iterationHeader.downloadButton
// i18n-namespace: components/mentoring/session/iteration-view
import React from 'react'
import { usePanel } from '@/hooks/use-panel'
import { Icon } from '@/components/common'
import CopyToClipboardButton from '@/components/common/CopyToClipboardButton'
import { useAppTranslation } from '@/i18n/useAppTranslation'

export const DownloadButton = ({
  command,
}: {
  command: string
}): JSX.Element => {
  const { t } = useAppTranslation('components/mentoring/session/iteration-view')
  const { open, setOpen, buttonAttributes, panelAttributes } = usePanel({
    placement: 'top',
    offset: 10,
  })

  return (
    <>
      <button
        className="btn-s btn-default download-btn"
        type="button"
        onClick={() => setOpen(!open)}
        {...buttonAttributes}
      >
        <Icon
          icon="download"
          alt={t('iterationHeader.downloadButton.downloadSolution')}
        />
      </button>
      {open ? (
        <div {...panelAttributes}>
          <DownloadPanel command={command} />
        </div>
      ) : null}
    </>
  )
}

{
  /*TODO: Style dropdown */
}
const DownloadPanel = ({ command }: { command: string }): JSX.Element => {
  const { t } = useAppTranslation('components/mentoring/session/iteration-view')
  return (
    <div className="z-tooltip bg-backgroundColorA shadow-lgZ1 py-24 px-24 rounded-8">
      <h3 className="text-h5 mb-8">
        {t('iterationHeader.downloadButton.downloadThisSolutionViaCli')}
      </h3>
      <p className="text-p-base mb-8">
        {t('iterationHeader.downloadButton.solutionDownloadedIntoSubdirectory')}
      </p>
      <CopyToClipboardButton textToCopy={command} />
    </div>
  )
}
