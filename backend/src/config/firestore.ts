import mongoose, { type ConnectOptions } from 'mongoose'
import { config } from './index'

// Never forward Google credentials to a caller-supplied MongoDB host.
export const firestoreHost = 'ea5ffc41-7c00-4a96-b8bf-6db9f70020b7.eur3.firestore.goog'
export const firestoreUri = `mongodb://${firestoreHost}:443/vitalink?loadBalanced=true&tls=true&retryWrites=false&authMechanism=MONGODB-OIDC`
export const useFirestore = config.databaseUrl === firestoreUri

// Index creation is a separate operator action. Never accept requests against
// an unprovisioned target, even if a new Cloud Run revision connects successfully.
export async function verifyFirestoreIndexes() {
  await Promise.all(Object.values(mongoose.models).map(async model => {
    const expected = model.schema.indexes()
    if (!expected.length) return
    const actual = await model.collection.indexes()
    for (const [key, options] of expected) {
      const match = actual.find(index => JSON.stringify(index.key) === JSON.stringify(key))
      if (!match || Boolean(match.unique) !== Boolean(options.unique) ||
          Boolean(match.sparse) !== Boolean(options.sparse) ||
          match.expireAfterSeconds !== options.expireAfterSeconds ||
          ('refresh_token_history_hashes' in key && !match.firestoreOptions?.multikey)) {
        throw new Error('Missing or incompatible Firestore index: ' + model.modelName + '.' + Object.keys(key).join(','))
      }
    }
  }))
}

export function databaseOptions(): ConnectOptions {
  if (!useFirestore) {
    if (config.databaseUrl.includes('.firestore.goog')) {
      throw new Error('Unexpected Firestore endpoint or connection options')
    }
    return {}
  }
  return {
    autoIndex: false,
    autoCreate: false,
    authMechanismProperties: {
      ALLOWED_HOSTS: [firestoreHost],
      ENVIRONMENT: 'gcp',
      TOKEN_RESOURCE: 'FIRESTORE',
    },
  }
}
