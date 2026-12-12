import { FileAssetStorageProvider } from '@alias/models/fileasset.model'
import { config } from './index'

export function providerForBucket(bucket: string) {
  return config.gcsBucket && bucket === config.gcsBucket
    ? FileAssetStorageProvider.GCS
    : FileAssetStorageProvider.S3_COMPATIBLE
}

export function checkedBucket(asset: { bucket: string, storage_provider?: string }) {
  const provider = asset.storage_provider ?? FileAssetStorageProvider.S3_COMPATIBLE
  if (provider !== providerForBucket(asset.bucket) ||
      (provider === FileAssetStorageProvider.S3_COMPATIBLE && config.gcsBucket === config.bucketName && config.gcsBucket)) {
    throw new Error('Storage configuration does not match the recorded file provider')
  }
  return asset.bucket
}
