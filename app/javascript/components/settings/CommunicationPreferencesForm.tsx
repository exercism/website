// i18n-key-prefix:
// i18n-namespace: components/settings/CommunicationPreferencesForm.tsx
import React, { useState, useCallback } from 'react'
import { Icon, GraphicalIcon } from '@/components/common'
import { FormButton } from '@/components/common/FormButton'
import { CommunicationPreferences } from '@/components/types'
import { useSettingsMutation } from './useSettingsMutation'
import { FormMessage } from './FormMessage'
import { useAppTranslation } from '@/i18n/useAppTranslation'

type Links = {
  update: string
}

const DEFAULT_ERROR = new Error('Unable to change preferences')

// The sections of the form, in order.
const GROUPS: (keyof CommunicationPreferences)[] = [
  'mentoring',
  'forum',
  'product',
]

export default function CommunicationPreferencesForm({
  defaultPreferences,
  links,
}: {
  defaultPreferences: CommunicationPreferences
  links: Links
}): JSX.Element {
  const { t } = useAppTranslation(
    'components/settings/CommunicationPreferencesForm.tsx'
  )
  const titles: Record<keyof CommunicationPreferences, string> = {
    mentoring: t('mentoring.title'),
    forum: t('forum.title'),
    product: t('product.title'),
  }
  const [preferences, setPreferences] = useState(defaultPreferences)
  const { mutation, status, error } = useSettingsMutation({
    endpoint: links.update,
    method: 'PATCH',
    body: {
      communication_preferences: GROUPS.flatMap(
        (group) => preferences[group]
      ).reduce<Record<string, boolean>>((data, p) => {
        data[p.key] = p.value

        return data
      }, {}),
    },
  })

  const handleSubmit = useCallback(
    (e) => {
      e.preventDefault()

      mutation()
    },
    [mutation]
  )

  const handlePreferenceChange = useCallback(
    (changedPreference, key: keyof CommunicationPreferences) => {
      return (e: React.ChangeEvent<HTMLInputElement>) => {
        setPreferences({
          ...preferences,
          [key]: preferences[key].map((p) =>
            p.key === changedPreference.key
              ? { ...changedPreference, value: e.target.checked }
              : p
          ),
        })
      }
    },
    [preferences]
  )

  return (
    <form data-turbo="false" onSubmit={handleSubmit}>
      {GROUPS.filter((group) => preferences[group].length > 0).map((group) => (
        <React.Fragment key={group}>
          <h2>{titles[group]}</h2>
          {preferences[group].map((p) => (
            <label className="c-checkbox-wrapper" key={p.key}>
              <input
                type="checkbox"
                checked={p.value}
                onChange={handlePreferenceChange(p, group)}
              />
              <div className="row">
                <div className="c-checkbox">
                  <GraphicalIcon icon="checkmark" />
                </div>
                {p.label}
              </div>
            </label>
          ))}
        </React.Fragment>
      ))}
      <div className="form-footer">
        <FormButton status={status} className="btn-primary btn-m">
          {t('formButton.changePreferences')}
        </FormButton>
        <FormMessage
          status={status}
          defaultError={DEFAULT_ERROR}
          error={error}
          SuccessMessage={SuccessMessage}
        />
      </div>
    </form>
  )
}

const SuccessMessage = () => {
  const { t } = useAppTranslation(
    'components/settings/CommunicationPreferencesForm.tsx'
  )
  return (
    <div className="status success">
      <Icon icon="completed-check-circle" alt={t('successMessage.alt')} />
      {t('successMessage.updatedPreferences')}
    </div>
  )
}
