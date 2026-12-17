// i18n-key-prefix:
// i18n-namespace: components/settings/CommunicationPreferencesForm.tsx
import React, { useState, useCallback, useEffect } from 'react'
import toast, { Toaster } from 'react-hot-toast'
import { ToggleSwitch } from '@/components/common/ToggleSwitch'
import {
  CommunicationPreference,
  CommunicationPreferences,
} from '@/components/types'
import { sendRequest } from '@/utils/send-request'
import { useAppTranslation } from '@/i18n/useAppTranslation'
import { TOAST_OPTIONS } from '@/utils/toast-options'

type Links = {
  update: string
}

type Group = keyof CommunicationPreferences

export default function CommunicationPreferencesForm({
  defaultPreferences,
  links,
  notice,
  alert,
}: {
  defaultPreferences: CommunicationPreferences
  links: Links
  // A message from the page, such as the unsubscribe page's, shown as a toast.
  notice?: string | null
  alert?: string | null
}): JSX.Element {
  const { t } = useAppTranslation(
    'components/settings/CommunicationPreferencesForm.tsx'
  )
  const [preferences, setPreferences] = useState(defaultPreferences)
  const [savingKeys, setSavingKeys] = useState<readonly string[]>([])

  // A fixed id, so the message shows once even if this runs twice.
  useEffect(() => {
    if (notice) toast.success(notice, { id: 'page-notice' })
    if (alert) toast.error(alert, { id: 'page-alert' })
  }, [notice, alert])

  const groups: { id: Group; title: string }[] = [
    { id: 'mentor', title: t('mentor.title') },
    { id: 'student', title: t('student.title') },
    { id: 'forum', title: t('forum.title') },
    { id: 'achievements', title: t('achievements.title') },
    { id: 'misc', title: t('misc.title') },
  ]
  const visibleGroups = groups.filter(({ id }) => preferences[id].length > 0)

  const setValue = useCallback((group: Group, key: string, value: boolean) => {
    setPreferences((current) => ({
      ...current,
      [group]: current[group].map((p) => (p.key === key ? { ...p, value } : p)),
    }))
  }, [])

  const handleToggle = useCallback(
    async (group: Group, preference: CommunicationPreference) => {
      const { key } = preference
      const value = !preference.value

      setValue(group, key, value)
      setSavingKeys((current) => [...current, key])

      try {
        await sendRequest({
          endpoint: links.update,
          method: 'PATCH',
          body: JSON.stringify({ communication_preferences: { [key]: value } }),
        }).fetch
      } catch {
        setValue(group, key, !value)
        toast.error(t('errorMessage'))
      } finally {
        setSavingKeys((current) => current.filter((k) => k !== key))
      }
    },
    [links.update, setValue, t]
  )

  return (
    <div className="c-communication-preferences">
      {visibleGroups.map((group) => (
        <div className="group" key={group.id}>
          <h2>{group.title}</h2>
          {preferences[group.id].map((p) => (
            <div className="preference" key={p.key}>
              <span id={`communication-preference-${p.key}`}>{p.label}</span>
              <ToggleSwitch
                checked={p.value}
                disabled={savingKeys.includes(p.key)}
                labelledBy={`communication-preference-${p.key}`}
                onToggle={() => handleToggle(group.id, p)}
              />
            </div>
          ))}
        </div>
      ))}
      <Toaster position="bottom-center" toastOptions={TOAST_OPTIONS} />
    </div>
  )
}
