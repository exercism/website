import React from 'react'
import { fireEvent, render, screen } from '@testing-library/react'
import { router } from '@inertiajs/react'
import { EmptyThreads } from '@/components/forum/threads/EmptyThreads'
import { ThreadFilterMenu } from '@/components/forum/threads/ThreadFilterMenu'
import { ThreadListTabs } from '@/components/forum/threads/ThreadListTabs'

jest.mock('@inertiajs/react', () => ({
  Link: ({
    only,
    preserveState,
    ...props
  }: { only?: string[]; preserveState?: boolean } & Record<
    string,
    unknown
  >) => <a {...props} />,
  router: { get: jest.fn() },
}))

describe('EmptyThreads', () => {
  it('offers a signed-out visitor to log in, and then opens their list', () => {
    render(
      <EmptyThreads filter="unread" mine={[]} signInTo="/forum?filter=unread" />
    )

    expect(
      screen.getByText('Log in to see your unread threads')
    ).toBeInTheDocument()
    expect(screen.getByRole('link', { name: 'Log in' })).toHaveAttribute(
      'href',
      '/users/sign_in?auth_return_to=%2Fforum%3Ffilter%3Dunread'
    )
  })

  it('has no log in link for a signed-in user', () => {
    render(<EmptyThreads filter="unread" mine={[]} />)

    expect(screen.getByText("You're all caught up")).toBeInTheDocument()
    expect(screen.queryByRole('link')).toBeNull()
  })
})

describe('for a signed-out visitor', () => {
  it('Unread and New are buttons that visit nothing', () => {
    const onPersonalTab = jest.fn()
    render(
      <ThreadListTabs
        active="latest"
        counts={null}
        hrefFor={(tab) => `/forum?tab=${tab}`}
        onPersonalTab={onPersonalTab}
      />
    )

    fireEvent.click(screen.getByRole('button', { name: 'Unread' }))

    expect(onPersonalTab).toHaveBeenCalledWith('unread')
    expect(screen.getAllByRole('link')).toHaveLength(2)
  })

  it('a choice about your own threads in "Filter" visits nothing', () => {
    const onChoose = jest.fn()
    render(
      <ThreadFilterMenu
        selected={[]}
        status={null}
        hrefFor={() => '/forum'}
        onChoose={onChoose}
      />
    )

    fireEvent.click(screen.getByRole('button', { name: 'Filter' }))
    fireEvent.click(screen.getByRole('checkbox', { name: 'Started by me' }))

    expect(onChoose).toHaveBeenCalledWith(['started'])
    expect(router.get).not.toHaveBeenCalled()
  })
})
