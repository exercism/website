import React, { useState } from 'react'
import { useMutation } from '@tanstack/react-query'
import { sendRequest } from '@/utils/send-request'
import { Modal } from '@/components/modals/Modal'
import { FormButton } from '@/components/common/FormButton'
import { ErrorBoundary, ErrorMessage } from '@/components/ErrorBoundary'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import { parseVimrc } from '../../misc/CodeMirror/vimrc'

const DEFAULT_ERROR = new Error('Unable to save your vimrc')

export function VimrcModal({
  open,
  onClose,
  vimrc,
  onSave,
  endpoint,
}: {
  open: boolean
  onClose: () => void
  vimrc: string
  onSave: (vimrc: string) => void
  endpoint: string
}): JSX.Element {
  const { t } = useAppTranslation('components/editor/header')
  const [content, setContent] = useState(vimrc)
  const { skipped } = parseVimrc(content)

  const { mutate, status, error } = useMutation({
    mutationFn: async () => {
      const { fetch } = sendRequest({
        endpoint,
        method: 'PATCH',
        body: JSON.stringify({ user: { vimrc: content } }),
      })

      return fetch
    },
    onSuccess: () => {
      onSave(content)
      onClose()
    },
  })

  return (
    <Modal open={open} onClose={onClose} className="m-vimrc">
      <form
        data-turbo="false"
        onSubmit={(e) => {
          e.preventDefault()
          mutate()
        }}
      >
        <h3>{t('vimrc.title')}</h3>
        <label htmlFor="vimrc">{t('vimrc.instructions')}</label>
        <textarea
          id="vimrc"
          value={content}
          onChange={(e) => setContent(e.target.value)}
          placeholder={'nnoremap <Space> <C-f>\nnnoremap - <C-b>'}
          spellCheck={false}
          autoCapitalize="off"
          autoCorrect="off"
        />
        {skipped.length > 0 ? (
          <div className="skipped">
            <p>{t('vimrc.skipped', { count: skipped.length })}</p>
            <ul>
              {skipped.map((line) => (
                <li key={line.number}>
                  <span className="number">
                    {t('vimrc.line', { number: line.number })}
                  </span>{' '}
                  <code>{line.text}</code>
                </li>
              ))}
            </ul>
          </div>
        ) : null}
        {/* Cancel first and Save at the end, as in the site's dialogs. */}
        <div className="buttons">
          <FormButton
            type="button"
            status={status}
            onClick={onClose}
            className="btn-default btn-s"
          >
            {t('vimrc.cancel')}
          </FormButton>
          <FormButton
            type="submit"
            status={status}
            className="btn-primary btn-s"
          >
            {t('vimrc.save')}
          </FormButton>
        </div>
        <ErrorBoundary>
          <ErrorMessage error={error} defaultError={DEFAULT_ERROR} />
        </ErrorBoundary>
      </form>
    </Modal>
  )
}
