// i18n-key-prefix:
// i18n-namespace: components/settings/PhotoForm.tsx
import React, { useCallback, useEffect, useState } from 'react'
import { Trans } from 'react-i18next'
import toast, { Toaster } from 'react-hot-toast'
import { MutationStatus, useQueryClient } from '@tanstack/react-query'
import { Flair, User } from '../types'
import { AvatarSelector } from '../profile'
import { Icon } from '@/components/common/Icon'
import { SingleSelect } from '@/components/common/SingleSelect'
import { FLAIR_ICONS } from '@/components/user-identity/UserAvatar'
import type { UserIdentity } from '@/components/user-identity/useUserIdentity'
import { useSettingsMutation } from './useSettingsMutation'
import { FormMessage } from './FormMessage'
import { useAppTranslation } from '@/i18n/useAppTranslation'

type Links = {
  update: string
  delete: string
  insiders: string
}

export default function PhotoForm({
  defaultUser,
  flairs,
  links,
}: {
  defaultUser: User
  flairs: Flair[]
  links: Links
}): JSX.Element {
  const { t } = useAppTranslation('components/settings/PhotoForm.tsx')
  const { flair, select, status, error } = useFlair(
    defaultUser,
    links.update,
    t('photoForm.saved')
  )

  return (
    <div className="c-settings-photo-form">
      <h2>{t('photoForm.photoAndFlair')}</h2>
      <hr className="c-divider --small" />
      <AvatarSelector defaultUser={defaultUser} flair={flair} links={links} />
      <div className="flair field pt-20 mt-24 border-t-1 border-borderColor6">
        <div className="label">{t('photoForm.flair')}</div>
        <p className="text-p-base mb-12">{t('photoForm.chooseFlair')}</p>
        {flairs.length > 0 && flair ? (
          <SingleSelect<Flair>
            className="w-[250px]"
            options={flairs}
            value={flair}
            setValue={select}
            SelectedComponent={FlairOption}
            OptionComponent={FlairOption}
          />
        ) : (
          <p className="text-p-base">
            <Trans
              ns="components/settings/PhotoForm.tsx"
              i18nKey="photoForm.noFlairAvailable"
              components={{
                0: (
                  <a
                    className="text-prominentLinkColor"
                    href={links.insiders}
                  />
                ),
              }}
            />
          </p>
        )}
      </div>
      {status === 'error' ? (
        <div className="form-footer">
          <FormMessage
            status={status}
            error={error}
            defaultError={DEFAULT_ERROR}
            SuccessMessage={NoMessage}
          />
        </div>
      ) : null}
      <Toaster position="bottom-right" />
    </div>
  )
}

const DEFAULT_ERROR = new Error('Unable to save your flair')

// The toast says when a choice has saved.
const NoMessage = () => null

function FlairOption({ option }: { option: Flair }): JSX.Element {
  const { t } = useAppTranslation('components/settings/PhotoForm.tsx')

  return (
    <div className="flex items-center gap-12">
      <Icon icon={FLAIR_ICONS[option]} alt="" className="w-[24px] h-[24px]" />
      {t(`flairs.${option}.title`, { ns: 'components/common/FlairChip.tsx' })}
    </div>
  )
}

// Saves each choice as soon as it's made, and updates the user's avatars
// that read their identity from the query cache.
function useFlair(
  defaultUser: User,
  endpoint: string,
  savedMessage: string
): {
  flair: Flair | null
  select: (flair: Flair) => void
  status: MutationStatus
  error: unknown
} {
  const [flair, setFlair] = useState<Flair | null>(defaultUser.flair)
  const [savedFlair, setSavedFlair] = useState<Flair | null>(defaultUser.flair)
  const queryClient = useQueryClient()

  const { mutation, status, error } = useSettingsMutation({
    endpoint,
    method: 'PATCH',
    body: { user: { flair } },
    onSuccess: () => {
      setSavedFlair(flair)
      queryClient.setQueryData<UserIdentity>(
        ['user-identity', defaultUser.handle],
        (identity) => (identity ? { ...identity, flair } : identity)
      )
      toast.success(savedMessage)
    },
    onError: () => setFlair(savedFlair),
  })

  useEffect(() => {
    if (flair === savedFlair) return

    mutation()
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [flair])

  const select = useCallback((value: Flair) => setFlair(value), [])

  return { flair, select, status, error }
}
