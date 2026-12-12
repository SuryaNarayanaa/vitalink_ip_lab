import { Storage } from '@google-cloud/storage'
import { config } from './index'

let storage: Storage | undefined

function gcsBucket() {
  if (!config.gcsBucket) throw new Error('Missing GCS_BUCKET')
  storage ??= new Storage()
  return storage.bucket(config.gcsBucket)
}

export function gcsFile(key: string) {
  return gcsBucket().file(key)
}

export async function purgeGcsVersions(key: string) {
  const bucket = gcsBucket()
  const [metadata] = await bucket.getMetadata()
  if (Number(metadata.softDeletePolicy?.retentionDurationSeconds ?? 0) !== 0) {
    throw new Error('Permanent purge blocked by GCS soft delete policy')
  }
  // The SDK paginates automatically. Never delete other keys sharing the prefix.
  const [files] = await bucket.getFiles({ prefix: key, versions: true })
  for (const file of files) {
    if (file.name !== key) continue
    if (!file.generation) throw new Error('Missing GCS object generation')
    await file.delete({ ignoreNotFound: true })
  }
}
