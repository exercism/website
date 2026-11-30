import { useCallback, useEffect } from 'react'
import { useLocalStorage } from '../../utils/use-storage'
import { File } from '../types'

export const useSaveFiles = ({
  key,
  saveInterval,
  getFiles,
}: {
  key: string
  saveInterval: number
  getFiles: () => File[]
}): [File[], () => void] => {
  const [files, setFiles] = useLocalStorage<File[]>(
    `solution-files-${key}`,
    getFiles()
  )

  // Also called directly when something needs the editor's contents as they
  // are right now, rather than as of the last interval.
  const save = useCallback(() => {
    const newFiles = getFiles()

    if (JSON.stringify(files) === JSON.stringify(newFiles)) {
      return
    }

    setFiles(newFiles)
  }, [JSON.stringify(files), getFiles, setFiles])

  useEffect(() => {
    const interval = setInterval(save, saveInterval)

    return () => clearInterval(interval)
  }, [save, saveInterval])

  return [files, save]
}
