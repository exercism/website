import copy from 'copy-to-clipboard'

// Resolves to whether the text was copied. If it wasn't, copy-to-clipboard has
// shown a prompt with the text for the user to copy by hand.
export const copyToClipboard = async (text: string): Promise<boolean> => {
  try {
    return copy(text)
  } catch (error) {
    if (process.env.NODE_ENV == 'production') {
      throw error
    }
    return false
  }
}
