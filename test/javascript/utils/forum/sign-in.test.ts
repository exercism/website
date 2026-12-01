import { signInPath } from '@/utils/forum/sign-in'

describe('signInPath', () => {
  it('sends the user back to where they were', () => {
    expect(signInPath('/forum/t/welcome/71?page=2')).toBe(
      '/users/sign_in?auth_return_to=%2Fforum%2Ft%2Fwelcome%2F71%3Fpage%3D2'
    )
  })
})
