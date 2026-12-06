import React from 'react'
import { Link } from '@inertiajs/react'
import { GraphicalIcon } from '@/components/common/GraphicalIcon'
import { INERTIA_PATHS } from '@/utils/inertia-paths'

export type AdminNavItem = {
  title: string
  icon: string
  url: string
  isSelected: boolean
  isExternal?: boolean
  // The number of things to do on the page, shown as a red badge.
  count?: number
}

export type AdminNavProps = {
  overview: AdminNavItem
  groups: { title: string; items: AdminNavItem[] }[]
}

// The sidebar of the admin section, built by SerializeAdminNav. It has the
// same markup as ViewComponents::Admin::Nav, which draws it on HAML pages.
export function AdminNav({ overview, groups }: AdminNavProps): JSX.Element {
  return (
    <nav className="c-admin-nav" aria-label="Admin">
      <NavLink item={overview} />
      {groups.map((group) => (
        <section className="group" key={group.title}>
          <h2>{group.title}</h2>
          <ul>
            {group.items.map((item) => (
              <li key={item.url}>
                <NavLink item={item} />
              </li>
            ))}
          </ul>
        </section>
      ))}
    </nav>
  )
}

function NavLink({ item }: { item: AdminNavItem }): JSX.Element {
  const props = {
    href: item.url,
    className: item.isSelected ? 'selected' : undefined,
    'aria-current': item.isSelected ? ('page' as const) : undefined,
  }
  const content = (
    <>
      <GraphicalIcon icon={item.icon} />
      <span>{item.title}</span>
      {item.count ? (
        <span className="count" aria-label={`${item.count} to do`}>
          {item.count.toLocaleString('en')}
        </span>
      ) : null}
    </>
  )

  // Only a page rendered with Inertia can be swapped in. Every other admin
  // page is a full page load.
  return isInertiaPage(item.url) ? (
    <Link {...props}>{content}</Link>
  ) : (
    <a {...props}>{content}</a>
  )
}

function isInertiaPage(url: string): boolean {
  return INERTIA_PATHS.some((path) => path.test(url))
}
