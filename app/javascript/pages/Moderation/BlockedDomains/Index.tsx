import React, { useState } from 'react'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import { PageHead, type PageMeta } from '@/inertia/PageHead'
import { ModerationLayout } from '@/components/moderation/ModerationLayout'
import { LocalTime } from '@/inertia/BrowserOnly'
import { useModerationAction } from '@/hooks/moderation/use-moderation-action'
import {
  ConfirmDialog,
  type Confirmation,
} from '@/components/moderation/ConfirmDialog'
import type { BlockedDomain } from '@/components/moderation/types'

type Props = {
  domains: BlockedDomain[]
  links: { block: string }
  meta: PageMeta
}

export default function Index({ domains, links, meta }: Props): JSX.Element {
  const { t } = useAppTranslation('pages/Moderation/BlockedDomains/Index.tsx')

  return (
    <>
      <PageHead meta={meta} />
      <h1>{t('heading')}</h1>

      <p className="mb-24">{t('intro')}</p>

      <BlockDomainForm url={links.block} />

      {domains.length === 0 ? (
        <div className="c-admin-empty">{t('empty')}</div>
      ) : (
        <BlockedDomainsTable domains={domains} />
      )}
    </>
  )
}

Index.layout = ModerationLayout

function BlockDomainForm({ url }: { url: string }): JSX.Element {
  const { t } = useAppTranslation('pages/Moderation/BlockedDomains/Index.tsx')
  const { isRunning, run } = useModerationAction()
  const [domain, setDomain] = useState('')

  const handleSubmit = async (event: React.FormEvent) => {
    event.preventDefault()

    const isBlocked = await run(url, { body: { domain } })
    if (isBlocked) setDomain('')
  }

  return (
    <section className="c-admin-block-domain mb-32">
      <h2>{t('blockForm.heading')}</h2>
      <form onSubmit={handleSubmit}>
        <div className="field">
          <label htmlFor="block_domain_domain">{t('blockForm.domain')}</label>
          <input
            type="text"
            id="block_domain_domain"
            value={domain}
            onChange={(event) => setDomain(event.target.value)}
            placeholder={t('blockForm.placeholder')}
            required
            autoComplete="off"
            spellCheck={false}
          />
        </div>
        <button
          type="submit"
          className="btn-primary btn-m"
          disabled={isRunning}
        >
          {t('blockForm.submit')}
        </button>
      </form>
    </section>
  )
}

function BlockedDomainsTable({
  domains,
}: {
  domains: BlockedDomain[]
}): JSX.Element {
  const { t } = useAppTranslation('pages/Moderation/BlockedDomains/Index.tsx')
  const { isRunning, run } = useModerationAction()
  const [confirmation, setConfirmation] = useState<Confirmation | null>(null)

  return (
    <>
      <table className="c-admin-table c-admin-blocked-domains">
        <thead>
          <tr>
            <th>{t('table.domain')}</th>
            <th>{t('table.blockedOn')}</th>
            <th></th>
          </tr>
        </thead>
        <tbody>
          {domains.map((blockedDomain) => (
            <tr key={blockedDomain.id}>
              <td>{blockedDomain.domain}</td>
              <td>
                <LocalTime dateTime={blockedDomain.blockedAt} format="date" />
              </td>
              <td className="actions">
                <button
                  type="button"
                  className="btn-default btn-xs"
                  disabled={isRunning}
                  onClick={() =>
                    setConfirmation({
                      title: t('unblock.title', {
                        domain: blockedDomain.domain,
                      }),
                      description: t('unblock.description'),
                      confirmLabel: t('unblock.confirm'),
                      tone: 'red',
                      onConfirm: () =>
                        run(blockedDomain.links.remove, { method: 'DELETE' }),
                    })
                  }
                >
                  {t('table.remove')}
                </button>
              </td>
            </tr>
          ))}
        </tbody>
      </table>
      <ConfirmDialog
        confirmation={confirmation}
        onClose={() => setConfirmation(null)}
      />
    </>
  )
}
