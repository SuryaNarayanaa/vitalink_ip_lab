// Run only on an empty, provisioned database. No Atlas export, external calls or real phone numbers.
const { run, models, backend, mongoose } = require('./firestore.cjs')
const { randomBytes } = require('node:crypto')
const fs = require('node:fs')
const { resolve } = require('node:path')
const { ADMIN_ROLE_KEYS, DEFAULT_ADMIN_ROLE_POLICIES } = backend('./build/src/constants/admin-capabilities')
const { Hospital, AdminProfile, DoctorProfile, PatientProfile, User, SystemConfig, AdminRolePolicy } = models

run(async db => {
  if (!process.argv[2]) throw new Error('Supply a new credential file outside the repository')
  const file = resolve(process.argv[2])
  if (file.toLowerCase().startsWith(resolve(__dirname, '../..').toLowerCase())) throw new Error('Choose a private external path')
  for (const model of Object.values(mongoose.models)) {
    if (await db.collection(model.collection.name).findOne({}, { projection: { _id: 1 } })) {
      throw new Error('Demo seed requires empty collections')
    }
  }
  const credentials = ['ADMIN', 'DOCTOR', 'PATIENT'].map(role => ({
    login_id: 'DEMO' + role, password: 'Vl7!' + randomBytes(20).toString('base64url'),
  }))
  fs.writeFileSync(file, JSON.stringify(credentials, null, 2), { flag: 'wx', mode: 0o600 })
  await mongoose.connection.transaction(async session => {
    const save = (Model, values) => new Model(values).save({ session })
    const createUser = (idx, user_type, profile) => save(User, {
      ...credentials[idx], user_type, profile_id: profile._id, must_change_password: idx === 0,
    })
    await save(SystemConfig, { is_active: true })
    const hospital = await save(Hospital, {
      name: 'VitaLink Demo Hospital', code: 'DEMO', location: 'Demo City', admin_email: 'admin@example.invalid',
    })
    const admin = await createUser(0, 'ADMIN', await save(AdminProfile, { name: 'Demo Administrator', admin_role: 'app_admin' }))
    for (const role of ADMIN_ROLE_KEYS) {
      await save(AdminRolePolicy, {
        role_key: role, protected: role === 'app_admin', policy_version: 1,
        capabilities: DEFAULT_ADMIN_ROLE_POLICIES[role], updated_by: admin._id, change_reason: 'Initial demo policy',
      })
    }
    const phone_verification = { status: 'VERIFIED', verified_at: new Date() }
    const doctor = await createUser(1, 'DOCTOR', await save(DoctorProfile, {
      name: 'Demo Doctor', hospital_id: hospital._id, contact_number: '+910000000001', phone_verification,
    }))
    await createUser(2, 'PATIENT', await save(PatientProfile, {
      hospital_id: hospital._id, assigned_doctor_id: doctor._id,
      demographics: { name: 'Demo Patient', phone: '+910000000002', phone_verification },
      weekly_dosage: {}, inr_history: [], health_logs: [],
    }))
  })
  console.log('Demo transaction committed. Credentials saved locally.')
})
