import '@hotwired/turbo-rails'

// As we're sensitive to the order of things across different packs
// we set a window-level constant to record when turbo has loaded
// so that other packs that haven't yet rendered events can respond to them
document.addEventListener('turbo:load', () => (window.turboLoaded = true))

import { initInertiaPaths } from '@/utils/inertia-paths'
import { initNavSection } from '@/utils/nav-section'
initInertiaPaths()
initNavSection()

import { initLocalePrefLinks } from '@/utils/locale-pref-cookie'
import { initLocaleBanner } from '@/utils/locale-banner'
initLocalePrefLinks()
initLocaleBanner()

import { initUserMenuLanguageSwitcher } from '@/utils/user-menu-language-switcher'
initUserMenuLanguageSwitcher()

import { captureSignupAttribution } from '@/utils/signup-attribution'
captureSignupAttribution()

import { initSignUpFlow } from '@/utils/sign-up-flow'
initSignUpFlow()

import { initReturningUserModal } from '@/utils/returning-user-modal'
initReturningUserModal()
