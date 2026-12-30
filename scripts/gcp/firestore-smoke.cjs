// Use only the generated demo accounts against the named database or the deployed GCP API.
const { run, backend, models } = require('./firestore.cjs')
const assert = require('node:assert/strict')
const fs = require('node:fs')
const credentials = JSON.parse(fs.readFileSync(process.argv[2], 'utf8'))
assert.deepEqual(credentials.map(x => x.login_id), ['DEMOADMIN', 'DEMODOCTOR', 'DEMOPATIENT'])

async function verify(origin) {
  async function request(path, body, token, expected = 200) {
    const response = await fetch(origin + '/api/v1' + path, {
      method: body ? 'POST' : 'GET',
      redirect: 'error',
      headers: { 'Content-Type': 'application/json', ...(token ? { Authorization: 'Bearer ' + token } : {}) },
      body: body ? JSON.stringify(body) : undefined,
    })
    const result = await response.json()
    console.log(path, response.status)
    assert.equal(response.status, expected, path + ' failed: ' + result.message)
    return result.data
  }
  for (const index of [1, 2]) {
    let session = await request('/auth/login', credentials[index])
    try {
      assert.equal(session.user.login_id, credentials[index].login_id)
      await request('/auth/me', null, session.token)
      await request(index === 1 ? '/doctors/profile' : '/patient/profile?view=home', null, session.token)
      if (index === 1) {
        const roster = await request('/doctors/patients', null, session.token)
        assert(JSON.stringify(roster).includes('Demo Patient'), 'Missing assigned demo patient')
      }
      const oldToken = session.token
      session = await request('/auth/refresh', { refresh_token: session.refresh_token })
      await request('/auth/me', null, oldToken, 401)
      await request('/auth/me', null, session.token)
    } finally {
      await request('/auth/logout', {}, session.token)
    }
    await request('/auth/me', null, session.token, 401)
  }
}

if (process.argv[3] === '--live') {
  verify('https://vitalink-api-5hnsssdjga-ew.a.run.app').catch(error => {
    console.error(error.message)
    process.exitCode = 1
  })
} else {
  run(async () => {
    assert.equal(await models.User.countDocuments(), 3)
    const app = backend('./build/src/app').default
    const server = app.listen(0, '127.0.0.1')
    await require('node:events').once(server, 'listening')
    try {
      await verify('http://127.0.0.1:' + server.address().port)
    } finally {
      server.close()
    }
  })
}
