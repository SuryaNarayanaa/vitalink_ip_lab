// Operator tools are deliberately bound to the new GCP database. Never load backend/.env.
const { createRequire } = require('node:module')
const { resolve } = require('node:path')
const { readFileSync } = require('node:fs')
const backend = createRequire(resolve(__dirname, '../../backend/package.json'))
process.env.DOTENV_CONFIG_PATH = resolve(__dirname, '.no-dotenv')
process.env.NODE_ENV = 'test'
process.env.MONGO_URI = 'mongodb://ea5ffc41-7c00-4a96-b8bf-6db9f70020b7.eur3.firestore.goog:443/vitalink?loadBalanced=true&tls=true&retryWrites=false&authMechanism=MONGODB-OIDC'
const mongoose = backend('mongoose')
const { firestoreUri, firestoreHost, useFirestore } = backend('./build/src/config/firestore')
const models = backend('./build/src/models')

async function run(operation) {
  const token = readFileSync(0, 'utf8').trim()
  if (!token || !useFirestore) throw new Error('Build backend and pipe a developer access token on stdin')
  try {
    await mongoose.connect(firestoreUri, {
      autoIndex: false,
      autoCreate: false,
      authMechanismProperties: {
        ALLOWED_HOSTS: [firestoreHost],
        OIDC_CALLBACK: async () => ({ accessToken: token }),
      },
    })
    await operation(mongoose.connection.db)
  } catch (error) {
    console.error(error.name, error.code, error.message.replaceAll(token, '[redacted]').slice(0, 300))
    process.exitCode = 1
  } finally {
    await mongoose.disconnect()
  }
}

module.exports = { run, backend, mongoose, models }
