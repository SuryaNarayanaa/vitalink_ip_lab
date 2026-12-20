import axios, { AxiosInstance } from 'axios';
import { GenericContainer, StartedTestContainer } from 'testcontainers';
import mongoose from 'mongoose';
import app from '@alias/app';
import { User, DoctorProfile, PatientProfile, AdminProfile, Notification, Hospital, AuditLog } from '@alias/models';
import { AuditAction } from '@alias/models/auditlog.model';
import { NotificationType } from '@alias/models/notification.model';
import http, { Server } from 'http';
import { DeleteObjectCommand } from '@aws-sdk/client-s3'
import client from '@alias/config/s3-client'
import { config } from '@alias/config'
import { attentionWindow } from '@alias/services/doctor-attention.service'
import * as notificationDeliveryService from '@alias/services/notification-delivery.service'
import { acquireDoctorAssignmentGuard, acquireDoctorMoveGuard, stampDoctorProfileFence } from '@alias/services/doctor-assignment.service'

describe('Doctor Routes', () => {
    let mongoContainer: StartedTestContainer;
    let server: Server;
    let api: AxiosInstance;
    let baseURL: string;
    let doctorToken: string;
    let doctorUser: any;
    let doctorProfile: any;
    let secondDoctorToken: string;
    let secondDoctorUser: any;
    let crossTenantDoctorUser: any;
    let patientUser: any;
    let patientProfile: any;
    let primaryHospital: any;
    let secondaryHospital: any;

    beforeAll(async () => {
        mongoContainer = await new GenericContainer('mongo:7.0')
            .withCommand(['--replSet', 'rs0', '--bind_ip_all'])
            .withExposedPorts(27017)
            .start();
        await mongoContainer.exec([
            'mongosh', '--quiet', '--eval',
            "rs.initiate({_id:'rs0',members:[{_id:0,host:'localhost:27017'}]})",
        ]);
        await mongoContainer.exec([
            'bash', '-c',
            "until mongosh --quiet --eval 'if (!db.hello().isWritablePrimary) quit(1)' >/dev/null 2>&1; do sleep 0.2; done",
        ]);
        const mongoUri = `mongodb://${mongoContainer.getHost()}:${mongoContainer.getMappedPort(27017)}/test?directConnection=true`;
        await mongoose.connect(mongoUri);

        server = app.listen(0);
        const address = server.address();
        const port = typeof address === 'object' && address !== null ? address.port : 3000;
        baseURL = `http://localhost:${port}`;
        api = axios.create({ baseURL, validateStatus: () => true });

        primaryHospital = await Hospital.create({
            code: 'TENANT_A',
            name: 'Tenant A Hospital',
            location: 'Coimbatore',
            admin_email: 'admin-a@example.com'
        });

        secondaryHospital = await Hospital.create({
            code: 'TENANT_B',
            name: 'Tenant B Hospital',
            location: 'Chennai',
            admin_email: 'admin-b@example.com'
        });

        doctorProfile = await DoctorProfile.create({
            name: 'Dr. John Doe',
            department: 'Cardiology',
            contact_number: '1234567890',
            hospital_id: primaryHospital._id,
            phone_verification: {
                status: 'VERIFIED',
                verified_at: new Date()
            }
        });

        doctorUser = await User.create({
            login_id: 'doctor001',
            password: 'doctor123',
            user_type: 'DOCTOR',
            profile_id: doctorProfile._id,
            is_active: true
        });

        const secondDoctorProfile = await DoctorProfile.create({
            name: 'Dr. Jane Smith',
            department: 'Neurology',
            contact_number: '0987654321',
            hospital_id: primaryHospital._id,
            phone_verification: {
                status: 'VERIFIED',
                verified_at: new Date()
            }
        });

        secondDoctorUser = await User.create({
            login_id: 'doctor002',
            password: 'doctor456',
            user_type: 'DOCTOR',
            profile_id: secondDoctorProfile._id,
            is_active: true
        });

        const crossTenantDoctorProfile = await DoctorProfile.create({
            name: 'Dr. Other Tenant',
            department: 'Cardiology',
            contact_number: '0987654322',
            hospital_id: secondaryHospital._id,
            phone_verification: {
                status: 'VERIFIED',
                verified_at: new Date()
            }
        });

        crossTenantDoctorUser = await User.create({
            login_id: 'doctor003',
            password: 'doctor789',
            user_type: 'DOCTOR',
            profile_id: crossTenantDoctorProfile._id,
            is_active: true
        });

        patientProfile = await PatientProfile.create({
            assigned_doctor_id: doctorUser._id,
            hospital_id: primaryHospital._id,
            demographics: {
                name: 'Test Patient',
                age: 45,
                gender: 'Male',
                phone: '9876543210',
                next_of_kin: {
                    name: 'Emergency Contact',
                    relation: 'Spouse',
                    phone: '9876543211'
                }
            },
            medical_config: {
                therapy_drug: 'Warfarin',
                therapy_start_date: new Date('2024-01-01'),
                target_inr: { min: 2.0, max: 3.0 }
            },
            weekly_dosage: {
                monday: 5,
                tuesday: 5,
                wednesday: 5,
                thursday: 5,
                friday: 5,
                saturday: 5,
                sunday: 5
            }
        });

        patientUser = await User.create({
            login_id: 'PAT001',
            password: '9876543210',
            user_type: 'PATIENT',
            profile_id: patientProfile._id,
            is_active: true
        });

        const doctorLoginResponse = await api.post('/api/auth/login', {
            login_id: 'doctor001',
            password: 'doctor123'
        });
        doctorToken = doctorLoginResponse.data.data.token;

        const secondDoctorLoginResponse = await api.post('/api/auth/login', {
            login_id: 'doctor002',
            password: 'doctor456'
        });
        secondDoctorToken = secondDoctorLoginResponse.data.data.token;
    }, 120000);

    afterAll(async () => {
        await mongoose.connection.dropDatabase();
        await mongoose.connection.close();
        await mongoContainer.stop();
        await new Promise<void>((resolve, reject) => {
            server.close((error) => error ? reject(error) : resolve());
        });
    }, 120000);

    describe('GET /api/doctors/patients', () => {
        test('should get all patients assigned to doctor', async () => {
            const response = await api.get('/api/doctors/patients', {
                headers: { Authorization: `Bearer ${doctorToken}` }
            });

            expect(response.status).toBe(200);
            expect(response.data.success).toBe(true);
            expect(response.data.data.patients).toBeDefined();
            expect(Array.isArray(response.data.data.patients)).toBe(true);
            expect(response.data.data.patients.length).toBeGreaterThan(0);
            expect(response.data.data.patients[0].login_id).toBe('PAT001');
        });

        test('roster counts the first day of the dose window and excludes today and older records', async () => {
            const { start, end, days } = attentionWindow(new Date());
            const earlier = new Date(start.getTime() - 86400000);
            const original = patientProfile.medical_config.taken_doses;
            await PatientProfile.updateOne({ _id: patientProfile._id }, {
                $set: { 'medical_config.taken_doses': [earlier, start, end] },
            });
            try {
                const response = await api.get('/api/doctors/patients?search=pat001', {
                    headers: { Authorization: 'Bearer ' + doctorToken },
                });
                expect(response.status).toBe(200);
                const [row] = response.data.data.patients;
                expect(row.attention.recording_gaps).toBe(days.length - 1);
                expect(row.medical_config).toBeUndefined();
                expect(row.inr_history).toBeUndefined();
            } finally {
                await PatientProfile.updateOne({ _id: patientProfile._id }, {
                    $set: { 'medical_config.taken_doses': original },
                });
            }
        });

        test('rechecks hospital eligibility and patient account activity on each roster read', async () => {
            const load = () => api.get('/api/doctors/patients', { headers: { Authorization: 'Bearer ' + doctorToken } });
            try {
                for (const state of [
                    { lifecycle_state: 'SUSPENDING' },
                    { lifecycle_state: 'STABLE', accepting_assignments: false },
                    { accepting_assignments: true, status: 'suspended' },
                ]) {
                    await Hospital.updateOne({ _id: primaryHospital._id }, { $set: state });
                    expect((await load()).status).toBe(403);
                }
                await Hospital.updateOne({ _id: primaryHospital._id }, { $set: { status: 'active' } });
                await User.updateOne({ _id: patientUser._id }, { $set: { is_active: false } });
                const response = await load();
                expect(response.status).toBe(200);
                expect(response.data.data.patients).toEqual([]);
            } finally {
                await Hospital.updateOne({ _id: primaryHospital._id }, {
                    $set: { lifecycle_state: 'STABLE', accepting_assignments: true, status: 'active' },
                });
                await User.updateOne({ _id: patientUser._id }, { $set: { is_active: true } });
            }
            const [row] = (await load()).data.data.patients;
            expect(row.login_id).toBe('PAT001');
            expect(row.account).toBeUndefined();
        });

        test('should omit non-active assigned patients from the roster', async () => {
            const [discharged, deceased] = await Promise.all([
                PatientProfile.create({
                    assigned_doctor_id: doctorUser._id,
                    hospital_id: primaryHospital._id,
                    account_status: 'Discharged',
                    demographics: {
                        name: 'Discharged Patient',
                        age: 50,
                        gender: 'Female',
                        phone: '9000000001',
                        next_of_kin: { name: 'Kin', relation: 'Spouse', phone: '9000000002' },
                    },
                    medical_config: {
                        therapy_drug: 'Warfarin',
                        therapy_start_date: new Date('2024-01-01'),
                        target_inr: { min: 2.0, max: 3.0 },
                    },
                }),
                PatientProfile.create({
                    assigned_doctor_id: doctorUser._id,
                    hospital_id: primaryHospital._id,
                    account_status: 'Deceased',
                    demographics: {
                        name: 'Deceased Patient',
                        age: 70,
                        gender: 'Male',
                        phone: '9000000003',
                        next_of_kin: { name: 'Kin', relation: 'Child', phone: '9000000004' },
                    },
                    medical_config: {
                        therapy_drug: 'Warfarin',
                        therapy_start_date: new Date('2024-01-01'),
                        target_inr: { min: 2.0, max: 3.0 },
                    },
                }),
            ]);

            try {
                const response = await api.get('/api/doctors/patients', {
                    headers: { Authorization: `Bearer ${doctorToken}` },
                });

                expect(response.status).toBe(200);
                const ids = (response.data.data.patients as Array<{ _id: string }>).map((p) => String(p._id));
                expect(ids).toContain(String(patientProfile._id));
                expect(ids).not.toContain(String(discharged._id));
                expect(ids).not.toContain(String(deceased._id));
            } finally {
                await PatientProfile.deleteMany({ _id: { $in: [discharged._id, deceased._id] } });
            }
        });

        test('should return empty array if doctor has no patients', async () => {
            const response = await api.get('/api/doctors/patients', {
                headers: { Authorization: `Bearer ${secondDoctorToken}` }
            });

            expect(response.status).toBe(200);
            expect(response.data.success).toBe(true);
            expect(response.data.data.patients).toBeDefined();
            expect(Array.isArray(response.data.data.patients)).toBe(true);
            expect(response.data.data.patients.length).toBe(0);
        });

        test('should fail closed when the requesting doctor has no hospital', async () => {
            await DoctorProfile.findByIdAndUpdate(doctorProfile._id, { $unset: { hospital_id: 1 } });
            const response = await api.get('/api/doctors/patients', {
                headers: { Authorization: `Bearer ${doctorToken}` }
            });
            await DoctorProfile.findByIdAndUpdate(doctorProfile._id, { hospital_id: primaryHospital._id });

            expect(response.status).toBe(403);
            expect(response.data.message).toMatch(/hospital/i);
        });

        test('should fail without authentication token', async () => {
            const response = await api.get('/api/doctors/patients');

            expect(response.status).toBe(401);
            expect(response.data.success).toBe(false);
        });

        test('should fail with invalid token', async () => {
            const response = await api.get('/api/doctors/patients', {
                headers: { Authorization: 'Bearer invalidtoken123' }
            });

            expect(response.status).toBe(401);
            expect(response.data.success).toBe(false);
        });
    });

    describe('GET /api/doctors/patients/:op_num', () => {
        test('should get specific patient by op_num', async () => {
            const response = await api.get('/api/doctors/patients/PAT001', {
                headers: { Authorization: `Bearer ${doctorToken}` }
            });

            expect(response.status).toBe(200);
            expect(response.data.success).toBe(true);
            expect(response.data.data.patient).toBeDefined();
            expect(response.data.data.patient.demographics.name).toBe('Test Patient');
        });

        test('should fail when assigned doctor and patient hospital differ', async () => {
            await PatientProfile.findByIdAndUpdate(patientProfile._id, { hospital_id: secondaryHospital._id });

            const response = await api.get('/api/doctors/patients/PAT001', {
                headers: { Authorization: `Bearer ${doctorToken}` }
            });

            expect(response.status).toBe(403);
            expect(response.data.success).toBe(false);
            expect(response.data.message).toContain('Cross-tenant');

            await PatientProfile.findByIdAndUpdate(patientProfile._id, { hospital_id: primaryHospital._id });
        });

        test('should fail with non-existent op_num', async () => {
            const response = await api.get('/api/doctors/patients/INVALID001', {
                headers: { Authorization: `Bearer ${doctorToken}` }
            });

            expect(response.status).toBe(404);
            expect(response.data.success).toBe(false);
            expect(response.data.message).toBe('Patient not found');
        });

        test('should fail without authentication', async () => {
            const response = await api.get('/api/doctors/patients/PAT001');

            expect(response.status).toBe(401);
            expect(response.data.success).toBe(false);
        });
    });

    describe('POST /api/doctors/patients', () => {
        test('should create new patient with all required fields', async () => {
            const newPatient = {
                name: 'New Patient',
                op_num: 'PAT002',
                age: 50,
                gender: 'Female',
                contact_no: '8888888888',
                target_inr_min: 2.5,
                target_inr_max: 3.5,
                therapy: 'Warfarin',
                therapy_start_date: '2024-01-15',
                prescription: {
                    monday: 4,
                    tuesday: 4,
                    wednesday: 4,
                    thursday: 4,
                    friday: 4,
                    saturday: 4,
                    sunday: 4
                },
                medical_history: [{
                    diagnosis: 'Atrial Fibrillation',
                    duration_value: 2,
                    duration_unit: 'Years'
                }],
                kin_name: 'Family Contact',
                kin_relation: 'Sibling',
                kin_contact_number: '7777777777'
            };

            const response = await api.post('/api/doctors/patients', newPatient, {
                headers: { Authorization: `Bearer ${doctorToken}` }
            });

            expect(response.status).toBe(201);
            expect(response.data.success).toBe(true);
            expect(response.data.data.patient).toBeDefined();
            expect(response.data.data.patient.demographics.name).toBe('New Patient');
            expect(response.data.data.patient.demographics.phone_verification.status).toBe('PENDING');
            expect(response.data.data.patient.hospital_id).toBe(primaryHospital._id.toString());
            expect(response.data.data.temporary_password).toBeDefined();
            expect(response.data.data.temporary_password).not.toBe(newPatient.contact_no);
            expect(response.data.data.must_change_password).toBe(true);
            const createdUser = await User.findOne({ login_id: newPatient.op_num });
            expect(createdUser?.must_change_password).toBe(true);
        });

        test('should create patient with minimum required fields', async () => {
            const minimalPatient = {
                name: 'Minimal Patient',
                op_num: 'PAT003',
                gender: 'Male',
                contact_no: '7777777777',
                kin_contact_number: '6666666666'
            };

            const response = await api.post('/api/doctors/patients', minimalPatient, {
                headers: { Authorization: `Bearer ${doctorToken}` }
            });

            expect(response.status).toBe(201);
            expect(response.data.success).toBe(true);
            expect(response.data.data.patient).toBeDefined();
        });

        test('should fail closed instead of creating a tenantless patient', async () => {
            await DoctorProfile.updateOne({ _id: doctorProfile._id }, { $unset: { hospital_id: 1 } });
            const response = await api.post('/api/doctors/patients', {
                name: 'Tenantless Patient', op_num: 'PAT_NO_TENANT', gender: 'Male',
                contact_no: '7555555555', kin_contact_number: '7666666666',
            }, { headers: { Authorization: `Bearer ${doctorToken}` } });
            await DoctorProfile.updateOne({ _id: doctorProfile._id }, { $set: { hospital_id: primaryHospital._id } });

            expect(response.status).toBe(403);
            expect(await User.findOne({ login_id: 'PAT_NO_TENANT' })).toBeNull();
        });

        test('should remove the profile when patient user creation fails on standalone Mongo', async () => {
            const startSessionSpy = jest.spyOn(mongoose, 'startSession').mockResolvedValue({
                withTransaction: jest.fn().mockRejectedValue(new Error('Transaction numbers are only allowed on a replica set member')),
                endSession: jest.fn(),
            } as any);
            const createUserSpy = jest.spyOn(User, 'create').mockRejectedValue(new Error('Simulated patient user creation failure'));
            const patientName = 'Patient Cleanup Verification';

            try {
                const response = await api.post('/api/doctors/patients', {
                    name: patientName,
                    op_num: 'PAT_CLEANUP',
                    gender: 'Male',
                    contact_no: '7111111111',
                    kin_contact_number: '7222222222',
                }, {
                    headers: { Authorization: `Bearer ${doctorToken}` },
                });

                expect(response.status).toBe(500);
                expect(await PatientProfile.countDocuments({ 'demographics.name': patientName })).toBe(0);
            } finally {
                createUserSpy.mockRestore();
                startSessionSpy.mockRestore();
            }
        });

        test('preserves the published User/Profile pair when a successor reassigns before final guard validation', async () => {
            const startSessionSpy = jest.spyOn(mongoose, 'startSession').mockResolvedValue({
                withTransaction: jest.fn().mockRejectedValue(new Error('Transaction numbers are only allowed on a replica set member')),
                endSession: jest.fn(),
            } as any);
            const originalCreate = User.create.bind(User);
            let previousGuard: Awaited<ReturnType<typeof acquireDoctorMoveGuard>> | undefined;
            let targetGuard: Awaited<ReturnType<typeof acquireDoctorAssignmentGuard>> | undefined;
            const spy = jest.spyOn(User, 'create').mockImplementationOnce((async (...args: any[]) => {
                const created: any = await originalCreate(...args as any);
                const createdUser = Array.isArray(created) ? created[0] : created;
                await User.updateOne({ _id: doctorUser._id }, {
                    $set: { 'doctor_operation_lock.expires_at': new Date(Date.now() - 1_000) },
                });
                previousGuard = await acquireDoctorMoveGuard(doctorUser._id);
                await stampDoctorProfileFence(doctorUser.profile_id, previousGuard);
                targetGuard = await acquireDoctorAssignmentGuard(secondDoctorUser._id);
                await stampDoctorProfileFence(secondDoctorUser.profile_id, {
                    fenceToken: targetGuard.fenceToken, assertOwned: targetGuard.assertOwned,
                });
                await PatientProfile.updateOne({ _id: createdUser.profile_id }, {
                    $set: {
                        assigned_doctor_id: secondDoctorUser._id,
                        assigned_doctor_fence: targetGuard.fenceToken,
                    },
                });
                return created;
            }) as any);
            try {
                const response = await api.post('/api/doctors/patients', {
                    name: 'Successor Assigned Patient', op_num: 'PAT_SUCCESSOR_PAIR', gender: 'Male',
                    contact_no: '7333333333', kin_contact_number: '7444444444',
                }, { headers: { Authorization: `Bearer ${doctorToken}` } });
                expect(response.status).toBe(201);
                const createdUser = await User.findOne({ login_id: 'PAT_SUCCESSOR_PAIR' }).lean();
                expect(createdUser).toBeTruthy();
                const createdProfile = await PatientProfile.findById(createdUser?.profile_id).lean();
                expect(createdProfile).toBeTruthy();
                expect(String(createdProfile?.assigned_doctor_id)).toBe(String(secondDoctorUser._id));
            } finally {
                spy.mockRestore();
                startSessionSpy.mockRestore();
                if (targetGuard) await targetGuard();
                if (previousGuard) await previousGuard.release();
                const createdUser = await User.findOne({ login_id: 'PAT_SUCCESSOR_PAIR' }).lean();
                if (createdUser) await Promise.all([
                    User.deleteOne({ _id: createdUser._id }),
                    PatientProfile.deleteOne({ _id: createdUser.profile_id }),
                ]);
                await User.updateOne({ _id: doctorUser._id }, { $unset: { doctor_operation_lock: 1 } });
            }
        });

        test('should fail with duplicate op_num', async () => {
            const duplicatePatient = {
                name: 'Duplicate Patient',
                op_num: 'PAT001',
                gender: 'Male',
                contact_no: '5555555555',
                kin_contact_number: '4444444444'
            };

            const response = await api.post('/api/doctors/patients', duplicatePatient, {
                headers: { Authorization: `Bearer ${doctorToken}` }
            });

            expect(response.status).toBe(409);
            expect(response.data.success).toBe(false);
            expect(response.data.message).toBe('Patient with this OP number already exists');
        });

        test('should fail with missing required field - name', async () => {
            const invalidPatient = {
                op_num: 'PAT004',
                gender: 'Male',
                contact_no: '3333333333',
                kin_contact_number: '2222222222'
            };

            const response = await api.post('/api/doctors/patients', invalidPatient, {
                headers: { Authorization: `Bearer ${doctorToken}` }
            });

            expect(response.status).toBe(400);
            expect(response.data.success).toBe(false);
        });

        test('should fail with missing required field - op_num', async () => {
            const invalidPatient = {
                name: 'No OP Patient',
                gender: 'Male',
                contact_no: '3333333333',
                kin_contact_number: '2222222222'
            };

            const response = await api.post('/api/doctors/patients', invalidPatient, {
                headers: { Authorization: `Bearer ${doctorToken}` }
            });

            expect(response.status).toBe(400);
            expect(response.data.success).toBe(false);
        });

        test('should fail with invalid gender', async () => {
            const invalidPatient = {
                name: 'Invalid Gender Patient',
                op_num: 'PAT005',
                gender: 'InvalidGender',
                contact_no: '3333333333',
                kin_contact_number: '2222222222'
            };

            const response = await api.post('/api/doctors/patients', invalidPatient, {
                headers: { Authorization: `Bearer ${doctorToken}` }
            });

            expect(response.status).toBe(400);
            expect(response.data.success).toBe(false);
        });

        test('should fail with invalid contact_no length', async () => {
            const invalidPatient = {
                name: 'Invalid Contact Patient',
                op_num: 'PAT006',
                gender: 'Male',
                contact_no: '123',
                kin_contact_number: '2222222222'
            };

            const response = await api.post('/api/doctors/patients', invalidPatient, {
                headers: { Authorization: `Bearer ${doctorToken}` }
            });

            expect(response.status).toBe(400);
            expect(response.data.success).toBe(false);
        });

        test('should fail with non-numeric contact_no', async () => {
            const invalidPatient = {
                name: 'Invalid Contact Patient',
                op_num: 'PAT006A',
                gender: 'Male',
                contact_no: '12345abcde',
                kin_contact_number: '2222222222'
            };

            const response = await api.post('/api/doctors/patients', invalidPatient, {
                headers: { Authorization: `Bearer ${doctorToken}` }
            });

            expect(response.status).toBe(400);
            expect(response.data.success).toBe(false);
        });

        test('should fail without authentication', async () => {
            const newPatient = {
                name: 'Unauthorized Patient',
                op_num: 'PAT007',
                gender: 'Male',
                contact_no: '1111111111',
                kin_contact_number: '0000000000'
            };

            const response = await api.post('/api/doctors/patients', newPatient);

            expect(response.status).toBe(401);
            expect(response.data.success).toBe(false);
        });
    });

    describe('PATCH /api/doctors/patients/:op_num/reassign', () => {
        test('should reassign patient to another doctor', async () => {
            const response = await api.patch('/api/doctors/patients/PAT001/reassign', {
                new_doctor_id: 'doctor002'
            }, {
                headers: { Authorization: `Bearer ${doctorToken}` }
            });

            expect(response.status).toBe(200);
            expect(response.data.success).toBe(true);
            expect(response.data.data.patient).toBeDefined();

            const updatedPatient = await PatientProfile.findById(patientProfile._id);
            expect(updatedPatient.assigned_doctor_id.toString()).toBe(secondDoctorUser._id.toString());
            const audit = await AuditLog.findOne({
                action: AuditAction.PATIENT_REASSIGN,
                resource_id: String(patientProfile._id),
                success: true,
            }).lean();
            expect(audit?.metadata).toMatchObject({
                patient_user_id: String(patientUser._id),
                previous_doctor_id: String(doctorUser._id),
                assigned_doctor_id: String(secondDoctorUser._id),
            });

            await PatientProfile.findByIdAndUpdate(patientProfile._id, {
                assigned_doctor_id: doctorUser._id
            });
        });

        test('should fail when reassigning patient to a doctor in another hospital', async () => {
            const response = await api.patch('/api/doctors/patients/PAT001/reassign', {
                new_doctor_id: 'doctor003'
            }, {
                headers: { Authorization: `Bearer ${doctorToken}` }
            });

            expect(response.status).toBe(403);
            expect(response.data.success).toBe(false);
            expect(response.data.message).toContain('Cross-tenant');
        });

        test('does not report or notify a stale target after a successor reassignment', async () => {
            const successorProfile = await DoctorProfile.create({
                name: 'Successor Doctor', department: 'Cardiology', contact_number: '9000012345',
                hospital_id: primaryHospital._id,
            });
            const successorDoctor = await User.create({
                login_id: `successor-${Date.now()}`, password: 'Doctor@123', user_type: 'DOCTOR',
                profile_id: successorProfile._id, is_active: true,
            });
            const staleNotificationFilter = {
                user_id: patientUser._id,
                'data.change_type': 'DOCTOR_REASSIGNED',
                'data.changed_by_doctor_id': doctorUser._id,
            };
            const staleAuditFilter = {
                action: AuditAction.PATIENT_REASSIGN,
                resource_id: String(patientProfile._id), success: true,
                'metadata.assigned_doctor_id': String(secondDoctorUser._id),
            };
            const [notificationsBefore, auditsBefore] = await Promise.all([
                Notification.countDocuments(staleNotificationFilter),
                AuditLog.countDocuments(staleAuditFilter),
            ]);
            const original = PatientProfile.findOneAndUpdate.bind(PatientProfile);
            let replacementGuard: Awaited<ReturnType<typeof acquireDoctorMoveGuard>> | undefined;
            let successorWrite: Promise<unknown> | undefined;
            const spy = jest.spyOn(PatientProfile, 'findOneAndUpdate').mockImplementationOnce((async (...args: any[]) => {
                const committedToSecond = await original(...args);
                await User.updateOne({ _id: secondDoctorUser._id }, {
                    $set: { 'doctor_operation_lock.expires_at': new Date(Date.now() - 1_000) },
                });
                replacementGuard = await acquireDoctorMoveGuard(secondDoctorUser._id);
                successorWrite = Promise.resolve(PatientProfile.updateOne({ _id: patientProfile._id }, {
                    $set: { assigned_doctor_id: successorDoctor._id, assigned_doctor_fence: 77 },
                }));
                return committedToSecond as any;
            }) as any);
            try {
                const response = await api.patch('/api/doctors/patients/PAT001/reassign', {
                    new_doctor_id: 'doctor002',
                }, { headers: { Authorization: `Bearer ${doctorToken}` } });
                expect(response.status).toBe(409);
                await successorWrite;
                const actual = await PatientProfile.findById(patientProfile._id).lean();
                expect(String(actual?.assigned_doctor_id)).toBe(String(successorDoctor._id));
                expect(await Notification.countDocuments(staleNotificationFilter)).toBe(notificationsBefore);
                expect(await AuditLog.countDocuments(staleAuditFilter)).toBe(auditsBefore);
            } finally {
                spy.mockRestore();
                if (replacementGuard) await replacementGuard.release();
                await PatientProfile.updateOne({ _id: patientProfile._id }, {
                    $set: { assigned_doctor_id: doctorUser._id },
                });
                await Promise.all([
                    User.deleteOne({ _id: successorDoctor._id }),
                    DoctorProfile.deleteOne({ _id: successorProfile._id }),
                ]);
            }
        });

        test('should reject an inactive target doctor', async () => {
            await User.findByIdAndUpdate(secondDoctorUser._id, { is_active: false });
            const response = await api.patch('/api/doctors/patients/PAT001/reassign', {
                new_doctor_id: 'doctor002'
            }, {
                headers: { Authorization: `Bearer ${doctorToken}` }
            });
            await User.findByIdAndUpdate(secondDoctorUser._id, { is_active: true });

            expect(response.status).toBe(400);
            expect(response.data.message).toContain('inactive');
            expect((await PatientProfile.findById(patientProfile._id))?.assigned_doctor_id.toString())
                .toBe(doctorUser._id.toString());
        });

        test('should reject a target doctor without a hospital', async () => {
            await DoctorProfile.findByIdAndUpdate(secondDoctorUser.profile_id, { $unset: { hospital_id: 1 } });
            const response = await api.patch('/api/doctors/patients/PAT001/reassign', {
                new_doctor_id: 'doctor002'
            }, {
                headers: { Authorization: `Bearer ${doctorToken}` }
            });
            await DoctorProfile.findByIdAndUpdate(secondDoctorUser.profile_id, { hospital_id: primaryHospital._id });

            expect(response.status).toBe(403);
            expect(response.data.message).toMatch(/hospital/i);
        });

        test('should reject reassignment when the patient or current doctor lacks hospital ownership', async () => {
            await PatientProfile.findByIdAndUpdate(patientProfile._id, { $unset: { hospital_id: 1 } });
            const missingPatientHospital = await api.patch('/api/doctors/patients/PAT001/reassign', {
                new_doctor_id: 'doctor002'
            }, {
                headers: { Authorization: `Bearer ${doctorToken}` }
            });
            await PatientProfile.findByIdAndUpdate(patientProfile._id, { hospital_id: primaryHospital._id });

            await DoctorProfile.findByIdAndUpdate(doctorProfile._id, { $unset: { hospital_id: 1 } });
            const missingCurrentDoctorHospital = await api.patch('/api/doctors/patients/PAT001/reassign', {
                new_doctor_id: 'doctor002'
            }, {
                headers: { Authorization: `Bearer ${doctorToken}` }
            });
            await DoctorProfile.findByIdAndUpdate(doctorProfile._id, { hospital_id: primaryHospital._id });

            expect(missingPatientHospital.status).toBe(403);
            expect(missingCurrentDoctorHospital.status).toBe(403);
            expect(missingPatientHospital.data.message).toContain('assigned to a hospital');
            expect(missingCurrentDoctorHospital.data.message).toMatch(/hospital/i);
        });

        test('should fail with non-existent patient', async () => {
            const response = await api.patch('/api/doctors/patients/INVALID001/reassign', {
                new_doctor_id: 'doctor002'
            }, {
                headers: { Authorization: `Bearer ${doctorToken}` }
            });

            expect(response.status).toBe(404);
            expect(response.data.success).toBe(false);
            expect(response.data.message).toBe('Patient not found');
        });

        test('should fail with non-existent target doctor', async () => {
            const response = await api.patch('/api/doctors/patients/PAT001/reassign', {
                new_doctor_id: 'invalid_doctor'
            }, {
                headers: { Authorization: `Bearer ${doctorToken}` }
            });

            expect(response.status).toBe(400);
            expect(response.data.success).toBe(false);
            expect(response.data.message).toBe('Target doctor not found');
        });

        test('should fail without authentication', async () => {
            const response = await api.patch('/api/doctors/patients/PAT001/reassign', {
                new_doctor_id: 'doctor002'
            });

            expect(response.status).toBe(401);
            expect(response.data.success).toBe(false);
        });
    });

    describe('PUT /api/doctors/patients/:op_num/dosage', () => {
        test('should deny tenantless doctors from mutating hospitalized patient care', async () => {
            const before = await PatientProfile.findById(patientProfile._id).lean();
            const notificationsBefore = await Notification.countDocuments({ user_id: patientUser._id });
            await DoctorProfile.updateOne({ _id: doctorProfile._id }, { $unset: { hospital_id: 1 } });
            try {
                const [dosageResponse, reviewResponse] = await Promise.all([
                    api.put('/api/doctors/patients/PAT001/dosage', {
                        prescription: { monday: 9 }
                    }, { headers: { Authorization: `Bearer ${doctorToken}` } }),
                    api.put('/api/doctors/patients/PAT001/config', {
                        date: '31-12-2027'
                    }, { headers: { Authorization: `Bearer ${doctorToken}` } }),
                ]);

                expect(dosageResponse.status).toBe(403);
                expect(reviewResponse.status).toBe(403);
                const after = await PatientProfile.findById(patientProfile._id).lean();
                expect(after?.weekly_dosage).toEqual(before?.weekly_dosage);
                expect(after?.medical_config?.next_review_date?.toISOString())
                    .toBe(before?.medical_config?.next_review_date?.toISOString());
                expect(await Notification.countDocuments({ user_id: patientUser._id })).toBe(notificationsBefore);
            } finally {
                await DoctorProfile.updateOne(
                    { _id: doctorProfile._id },
                    { $set: { hospital_id: primaryHospital._id } },
                );
            }
        });

        test('should update patient dosage successfully', async () => {
            const newDosage = {
                monday: 6,
                tuesday: 6,
                wednesday: 6,
                thursday: 6,
                friday: 6,
                saturday: 6,
                sunday: 6
            };

            const response = await api.put('/api/doctors/patients/PAT001/dosage', {
                prescription: newDosage
            }, {
                headers: { Authorization: `Bearer ${doctorToken}` }
            });

            expect(response.status).toBe(200);
            expect(response.data.success).toBe(true);
            expect(response.data.data.patient).toBeDefined();
            expect(response.data.data.patient.weekly_dosage.monday).toBe(6);

            const latestNotification = await Notification.findOne({
                user_id: patientUser._id,
                type: NotificationType.DOCTOR_UPDATE
            }).sort({ createdAt: -1 });
            expect(latestNotification).toBeDefined();
            expect(latestNotification?.title).toBe('Dosage updated');
        });

        test('should update partial dosage schedule', async () => {
            const partialDosage = {
                monday: 7,
                friday: 7
            };

            const response = await api.put('/api/doctors/patients/PAT001/dosage', {
                prescription: partialDosage
            }, {
                headers: { Authorization: `Bearer ${doctorToken}` }
            });

            expect(response.status).toBe(200);
            expect(response.data.success).toBe(true);

        });

        test('should fail with non-existent patient', async () => {
            const response = await api.put('/api/doctors/patients/INVALID001/dosage', {
                prescription: { monday: 5 }
            }, {
                headers: { Authorization: `Bearer ${doctorToken}` }
            });

            expect(response.status).toBe(404);
            expect(response.data.success).toBe(false);
            expect(response.data.message).toBe('Patient not found');
        });

        test('should fail without authentication', async () => {
            const response = await api.put('/api/doctors/patients/PAT001/dosage', {
                prescription: { monday: 5 }
            });

            expect(response.status).toBe(401);
            expect(response.data.success).toBe(false);
        });
    });

    describe('GET /api/doctors/patients/:op_num/reports', () => {
        test('should get patient INR reports without presigned URLs by default', async () => {
            const patient = await PatientProfile.findById(patientProfile._id);
            patient.inr_history.push({
                test_date: new Date('2024-01-15'),
                inr_value: 2.5,
                is_critical: false,
                uploaded_at: new Date('2024-01-15T00:00:00.000Z'),
                file_url: 'uploads/test-report/12345.pdf',
                notes: 'Test report'
            });
            await patient.save();

            const response = await api.get('/api/doctors/patients/PAT001/reports', {
                headers: { Authorization: `Bearer ${doctorToken}` }
            });

            expect(response.status).toBe(200);
            const reportWithFile = response.data.data.inr_history.find(
                (r: any) => r.notes === 'Test report' || r.file_url
            );
            expect(reportWithFile).toBeDefined();
            // Default list payload keeps the storage key (no S3 signing).
            expect(reportWithFile.file_url).toBe('uploads/test-report/12345.pdf');
        });

        test('should get patient INR reports with presigned URLs when include_urls=true', async () => {
            // First add a report with file_url
            const patient = await PatientProfile.findById(patientProfile._id);
            patient.inr_history.push({
                test_date: new Date('2024-01-15'),
                inr_value: 2.5,
                is_critical: false,
                uploaded_at: new Date('2024-01-15T00:00:00.000Z'),
                file_url: 'uploads/test-report/12345.pdf',
                notes: 'Test report'
            });
            await patient.save();

            const response = await api.get('/api/doctors/patients/PAT001/reports', {
                headers: { Authorization: `Bearer ${doctorToken}` },
                params: { include_urls: 'true' },
            });

            expect(response.status).toBe(200);
            expect(response.data.success).toBe(true);
            expect(response.data.data.inr_history).toBeDefined();
            expect(Array.isArray(response.data.data.inr_history)).toBe(true);

            // Verify that file_url is converted to presigned URL
            const reportWithFile = response.data.data.inr_history.find(
                (r: any) => r.notes === 'Test report' || r.file_url
            );
            expect(reportWithFile).toBeDefined();
            expect(reportWithFile.file_url).toContain('https://');
            expect(reportWithFile.file_url).toContain('X-Amz-Algorithm');
            expect(reportWithFile.file_url).toContain('X-Amz-Signature');
            // Should not be the raw S3 key
            expect(reportWithFile.file_url).not.toBe('uploads/test-report/12345.pdf');
        });

        test('should fail with non-existent patient', async () => {
            const response = await api.get('/api/doctors/patients/INVALID001/reports', {
                headers: { Authorization: `Bearer ${doctorToken}` }
            });

            expect(response.status).toBe(404);
            expect(response.data.success).toBe(false);
        });

        test('should fail without authentication', async () => {
            const response = await api.get('/api/doctors/patients/PAT001/reports');

            expect(response.status).toBe(401);
            expect(response.data.success).toBe(false);
        });
    });

    describe('PUT /api/doctors/patients/:op_num/reports/:report_id', () => {
        let reportId: string;

        beforeAll(async () => {
            const patient = await PatientProfile.findById(patientProfile._id);
            patient.inr_history.push({
                test_date: new Date('2024-01-15'),
                inr_value: 2.5,
                is_critical: false,
                uploaded_at: new Date('2024-01-15T00:00:00.000Z'),
                file_url: 'test-file-url',
                notes: 'Initial test'
            });
            await patient.save();
            reportId = patient.inr_history[patient.inr_history.length - 1]._id.toString();
        });

        test('records explicit review with server-owned reviewer and timestamp', async () => {
            const response = await api.put(`/api/doctors/patients/PAT001/reports/${reportId}`, {
                mark_reviewed: true,
                notes: 'Reviewed against patient target'
            }, { headers: { Authorization: `Bearer ${doctorToken}` } });
            expect(response.status).toBe(200);
            expect(response.data.data.report.review_status).toBe('reviewed');
            expect(response.data.data.report.reviewed_by).toBe(String(doctorUser._id));
            expect(Number.isNaN(Date.parse(response.data.data.report.reviewed_at))).toBe(false);
            const reviewedNotification = await Notification.findOne({
                user_id: patientUser._id,
                type: NotificationType.DOCTOR_UPDATE,
                'data.report_id': reportId,
            }).sort({ createdAt: -1 }).lean();
            expect(reviewedNotification).not.toBeNull();
            expect((reviewedNotification as any).data.template_key).toBe('reportReviewed');
            expect((reviewedNotification as any).data.review_outcome).toBe('reviewed');
            const roster = await api.get('/api/doctors/patients', { headers: { Authorization: `Bearer ${doctorToken}` } });
            const patient = roster.data.data.patients.find((p: any) => p.login_id === 'PAT001');
            expect(patient.attention).toBeDefined();
            expect(patient.medical_config).toBeUndefined();
            expect(patient.weekly_dosage).toBeUndefined();
            const spoofed = await api.put(`/api/doctors/patients/PAT001/reports/${reportId}`, {
                mark_reviewed: true, reviewed_by: String(secondDoctorUser._id)
            }, { headers: { Authorization: `Bearer ${doctorToken}` } });
            expect(spoofed.status).toBe(400);
        });

        test('skips notification when report notes are unchanged without mark_reviewed and labels notes-only updates accurately', async () => {
            const patient = await PatientProfile.findById(patientProfile._id);
            patient.inr_history.push({
                test_date: new Date('2024-01-16'),
                inr_value: 2.6,
                is_critical: false,
                review_status: 'pending',
                uploaded_at: new Date('2024-01-16T00:00:00.000Z'),
                file_url: 'test-pending-file-url',
                notes: 'Initial pending note',
            });
            await patient.save();
            const pendingReportId = patient.inr_history[patient.inr_history.length - 1]._id.toString();

            try {
                await Notification.deleteMany({ user_id: patientUser._id, type: NotificationType.DOCTOR_UPDATE });

                // Sending identical notes without mark_reviewed must be a no-op with no patient notification.
                const noopRes = await api.put(`/api/doctors/patients/PAT001/reports/${pendingReportId}`, {
                    notes: 'Initial pending note'
                }, { headers: { Authorization: `Bearer ${doctorToken}` } });
                expect(noopRes.status).toBe(200);
                expect(noopRes.data.data.report.review_status).toBe('pending');
                expect(await Notification.countDocuments({
                    user_id: patientUser._id,
                    type: NotificationType.DOCTOR_UPDATE,
                })).toBe(0);

                // Saving modified notes without mark_reviewed keeps report pending and emits notes_updated metadata.
                const notesOnlyRes = await api.put(`/api/doctors/patients/PAT001/reports/${pendingReportId}`, {
                    notes: 'Pending follow-up observation'
                }, { headers: { Authorization: `Bearer ${doctorToken}` } });
                expect(notesOnlyRes.status).toBe(200);
                expect(notesOnlyRes.data.data.report.review_status).toBe('pending');
                const notesNotification = await Notification.findOne({
                    user_id: patientUser._id,
                    type: NotificationType.DOCTOR_UPDATE,
                    'data.report_id': pendingReportId,
                }).lean();
                expect(notesNotification).not.toBeNull();
                expect((notesNotification as any).data.template_key).toBe('reportUpdated');
                expect((notesNotification as any).data.review_outcome).toBe('notes_updated');
                expect((notesNotification as any).title).toBe('Doctor note added');
            } finally {
                await PatientProfile.updateOne(
                    { _id: patientProfile._id },
                    { $pull: { inr_history: { _id: new mongoose.Types.ObjectId(pendingReportId) } } },
                );
            }
        });

        test('should update report notes', async () => {
            const response = await api.put(`/api/doctors/patients/PAT001/reports/${reportId}`, {
                notes: 'Updated notes for the report'
            }, {
                headers: { Authorization: `Bearer ${doctorToken}` }
            });

            expect(response.status).toBe(200);
            expect(response.data.success).toBe(true);
            expect(response.data.data.report.notes).toBe('Updated notes for the report');
        });

        test('should keep a persisted report update successful when FCM delivery fails', async () => {
            const enqueueSpy = jest
                .spyOn(notificationDeliveryService, 'enqueueNotificationPush')
                .mockRejectedValueOnce(new Error('queue unavailable'));

            try {
                const response = await api.put(`/api/doctors/patients/PAT001/reports/${reportId}`, {
                    notes: 'Persist despite push failure'
                }, {
                    headers: { Authorization: `Bearer ${doctorToken}` }
                });

                expect(response.status).toBe(200);
                expect(enqueueSpy).toHaveBeenCalled();
                const persistedPatient = await PatientProfile.findById(patientProfile._id);
                expect(persistedPatient?.inr_history.id(reportId)?.notes).toBe('Persist despite push failure');
                expect(await Notification.findOne({
                    user_id: patientUser._id,
                    type: NotificationType.DOCTOR_UPDATE,
                    'data.change_type': 'REPORT_UPDATED',
                })).not.toBeNull();
            } finally {
                enqueueSpy.mockRestore();
            }
        });

        test('should update report critical status', async () => {
            const response = await api.put(`/api/doctors/patients/PAT001/reports/${reportId}`, {
                is_critical: true
            }, {
                headers: { Authorization: `Bearer ${doctorToken}` }
            });

            expect(response.status).toBe(200);
            expect(response.data.success).toBe(true);
            expect(response.data.data.report.is_critical).toBe(true);
        });

        test('should update both notes and critical status', async () => {
            const response = await api.put(`/api/doctors/patients/PAT001/reports/${reportId}`, {
                notes: 'Critical patient attention needed',
                is_critical: true
            }, {
                headers: { Authorization: `Bearer ${doctorToken}` }
            });

            expect(response.status).toBe(200);
            expect(response.data.success).toBe(true);
            expect(response.data.data.report.notes).toBe('Critical patient attention needed');
            expect(response.data.data.report.is_critical).toBe(true);
        });

        test('should fail with invalid report_id format', async () => {
            const response = await api.put('/api/doctors/patients/PAT001/reports/invalid_id', {
                notes: 'Test'
            }, {
                headers: { Authorization: `Bearer ${doctorToken}` }
            });

            expect([400, 404]).toContain(response.status);
            expect(response.data.success).toBe(false);
        });

        test('should fail with non-existent report_id', async () => {
            const fakeId = new mongoose.Types.ObjectId().toString();
            const response = await api.put(`/api/doctors/patients/PAT001/reports/${fakeId}`, {
                notes: 'Test'
            }, {
                headers: { Authorization: `Bearer ${doctorToken}` }
            });

            expect(response.status).toBe(404);
            if (response.data.success !== undefined) {
                expect(response.data.success).toBe(false);
            }
        });

        test('should fail without authentication', async () => {
            const response = await api.put(`/api/doctors/patients/PAT001/reports/${reportId}`, {
                notes: 'Test'
            });

            expect(response.status).toBe(401);
            expect(response.data.success).toBe(false);
        });
    });

    describe('PUT /api/doctors/patients/:op_num/config', () => {
        test('should update next review date with valid DD-MM-YYYY format', async () => {
            const response = await api.put('/api/doctors/patients/PAT001/config', {
                date: '15-03-2099'
            }, {
                headers: { Authorization: `Bearer ${doctorToken}` }
            });

            expect(response.status).toBe(200);
            expect(response.data.success).toBe(true);
            expect(response.data.data.patient).toBeDefined();
        });

        test('should fail with invalid date format', async () => {
            const response = await api.put('/api/doctors/patients/PAT001/config', {
                date: '2024-03-15'
            }, {
                headers: { Authorization: `Bearer ${doctorToken}` }
            });

            expect(response.status).toBe(400);
            expect(response.data.success).toBe(false);
            expect(response.data.message).toBe('Validation failed');
        });

        test('should reject a next review date in the past', async () => {
            const response = await api.put('/api/doctors/patients/PAT001/config', {
                date: '15-03-2024'
            }, { headers: { Authorization: `Bearer ${doctorToken}` } });

            expect(response.status).toBe(400);
        });

        test('should reject a review date before therapy starts', async () => {
            await PatientProfile.updateOne(
                { _id: patientProfile._id },
                { $set: { 'medical_config.therapy_start_date': new Date('2098-01-01T00:00:00.000Z') } },
            );
            try {
                const response = await api.put('/api/doctors/patients/PAT001/config', {
                    date: '15-03-2097'
                }, { headers: { Authorization: `Bearer ${doctorToken}` } });

                expect(response.status).toBe(400);
                expect(response.data.message).toMatch(/before therapy/i);
            } finally {
                await PatientProfile.updateOne(
                    { _id: patientProfile._id },
                    { $set: { 'medical_config.therapy_start_date': new Date('2024-01-01T00:00:00.000Z') } },
                );
            }
        });

        test('should atomically reject a review date when therapy start moves concurrently', async () => {
            await PatientProfile.updateOne({ _id: patientProfile._id }, {
                $set: {
                    'medical_config.therapy_start_date': new Date('2024-01-01T00:00:00.000Z'),
                    'medical_config.next_review_date': null,
                },
            });
            const original = PatientProfile.findOneAndUpdate.bind(PatientProfile);
            const spy = jest.spyOn(PatientProfile, 'findOneAndUpdate').mockImplementationOnce((async (...args: any[]) => {
                await PatientProfile.updateOne({ _id: patientProfile._id }, {
                    $set: { 'medical_config.therapy_start_date': new Date('2098-01-01T00:00:00.000Z') },
                });
                return original(...args) as any;
            }) as any);
            try {
                const response = await api.put('/api/doctors/patients/PAT001/config', {
                    date: '15-03-2097',
                }, { headers: { Authorization: `Bearer ${doctorToken}` } });
                expect(response.status).toBe(409);
                const profile = await PatientProfile.findById(patientProfile._id).lean();
                expect(profile?.medical_config?.next_review_date).toBeNull();
                expect(profile?.medical_config?.therapy_start_date).toEqual(new Date('2098-01-01T00:00:00.000Z'));
            } finally {
                spy.mockRestore();
                await PatientProfile.updateOne({ _id: patientProfile._id }, {
                    $set: { 'medical_config.therapy_start_date': new Date('2024-01-01T00:00:00.000Z') },
                });
            }
        });

        test('should fail with non-string date', async () => {
            const response = await api.put('/api/doctors/patients/PAT001/config', {
                date: 12345
            }, {
                headers: { Authorization: `Bearer ${doctorToken}` }
            });

            expect(response.status).toBe(400);
            expect(response.data.success).toBe(false);
        });

        test('should fail with non-existent patient', async () => {
            const response = await api.put('/api/doctors/patients/INVALID001/config', {
                date: '15-03-2099'
            }, {
                headers: { Authorization: `Bearer ${doctorToken}` }
            });

            expect(response.status).toBe(404);
            expect(response.data.success).toBe(false);
        });

        test('should fail without authentication', async () => {
            const response = await api.put('/api/doctors/patients/PAT001/config', {
                date: '15-03-2099'
            });

            expect(response.status).toBe(401);
            expect(response.data.success).toBe(false);
        });
    });

    describe('PUT /api/doctors/profile', () => {
        test('should update doctor name', async () => {
            const response = await api.put('/api/doctors/profile', {
                name: 'Dr. John Updated'
            }, {
                headers: { Authorization: `Bearer ${doctorToken}` }
            });

            expect(response.status).toBe(200);
            expect(response.data.success).toBe(true);

            const updated = await DoctorProfile.findById(doctorProfile._id);
            expect(updated.name).toBe('Dr. John Updated');
        });

        test('should update doctor department', async () => {
            const response = await api.put('/api/doctors/profile', {
                department: 'Neurology'
            }, {
                headers: { Authorization: `Bearer ${doctorToken}` }
            });

            expect(response.status).toBe(200);
            expect(response.data.success).toBe(true);

            const updated = await DoctorProfile.findById(doctorProfile._id);
            expect(updated.department).toBe('Neurology');
        });

        test('should update doctor contact number', async () => {
            await DoctorProfile.findByIdAndUpdate(doctorProfile._id, {
                phone_verification: {
                    status: 'VERIFIED',
                    verified_at: new Date()
                }
            });

            const response = await api.put('/api/doctors/profile', {
                contact_number: '9999999999'
            }, {
                headers: { Authorization: `Bearer ${doctorToken}` }
            });

            expect(response.status).toBe(200);
            expect(response.data.success).toBe(true);

            const updated = await DoctorProfile.findById(doctorProfile._id);
            expect(updated.contact_number).toBe('+919999999999');
            expect(updated.phone_verification.status).toBe('PENDING');
            expect(updated.phone_verification.verified_at).toBeUndefined();

            await DoctorProfile.findByIdAndUpdate(doctorProfile._id, {
                $set: {
                    phone_verification: {
                        status: 'VERIFIED',
                        verified_at: new Date()
                    }
                }
            });
        });

        test('should update multiple fields at once', async () => {
            const response = await api.put('/api/doctors/profile', {
                name: 'Dr. John Doe',
                department: 'Cardiology',
                contact_number: '1234567890'
            }, {
                headers: { Authorization: `Bearer ${doctorToken}` }
            });

            expect(response.status).toBe(200);
            expect(response.data.success).toBe(true);

            await DoctorProfile.findByIdAndUpdate(doctorProfile._id, {
                $set: {
                    phone_verification: {
                        status: 'VERIFIED',
                        verified_at: new Date(),
                    },
                },
            });
        });

        test('should fail with invalid contact_number length', async () => {
            const response = await api.put('/api/doctors/profile', {
                contact_number: '123'
            }, {
                headers: { Authorization: `Bearer ${doctorToken}` }
            });

            expect(response.status).toBe(400);
            expect(response.data.success).toBe(false);
        });

        test('should fail with empty name', async () => {
            const response = await api.put('/api/doctors/profile', {
                name: ''
            }, {
                headers: { Authorization: `Bearer ${doctorToken}` }
            });

            expect(response.status).toBe(400);
            expect(response.data.success).toBe(false);
        });

        test('should fail without authentication', async () => {
            const response = await api.put('/api/doctors/profile', {
                name: 'Test'
            });

            expect(response.status).toBe(401);
            expect(response.data.success).toBe(false);
        });
    });

    describe('GET /api/doctors/doctors', () => {
        test('should get all doctors', async () => {
            const response = await api.get('/api/doctors/doctors', {
                headers: { Authorization: `Bearer ${doctorToken}` }
            });

            expect(response.status).toBe(200);
            expect(response.data.success).toBe(true);
            expect(response.data.data.doctors).toBeDefined();
            expect(Array.isArray(response.data.data.doctors)).toBe(true);
            expect(response.data.data.doctors.length).toBeGreaterThanOrEqual(2);
            const ids = response.data.data.doctors.map((doctor: any) => doctor._id);
            expect(ids).toContain(doctorUser._id.toString());
            expect(ids).toContain(secondDoctorUser._id.toString());
            expect(ids).not.toContain(crossTenantDoctorUser._id.toString());
        });

        test('should not include password or salt in doctor data', async () => {
            const response = await api.get('/api/doctors/doctors', {
                headers: { Authorization: `Bearer ${doctorToken}` }
            });

            expect(response.status).toBe(200);
            response.data.data.doctors.forEach((doctor: any) => {
                expect(doctor.password).toBeUndefined();
                expect(doctor.salt).toBeUndefined();
            });
        });

        test('should fail without authentication', async () => {
            const response = await api.get('/api/doctors/doctors');

            expect(response.status).toBe(401);
            expect(response.data.success).toBe(false);
        });
    });

    describe('Doctor notifications', () => {
        beforeEach(async () => {
            await Notification.deleteMany({ user_id: doctorUser._id });
        });

        test('should list notifications with unread count', async () => {
            await Notification.create({
                user_id: doctorUser._id,
                type: NotificationType.SYSTEM_ANNOUNCEMENT,
                title: 'Doctor notice',
                message: 'Please check the updated policy.',
                is_read: false,
            });

            const response = await api.get('/api/doctors/notifications?page=1&limit=20', {
                headers: { Authorization: `Bearer ${doctorToken}` }
            });

            expect(response.status).toBe(200);
            expect(response.data.success).toBe(true);
            expect(response.data.data.unread_count).toBe(1);
            expect(Array.isArray(response.data.data.notifications)).toBe(true);
        });

        test('should mark a doctor notification as read', async () => {
            const created = await Notification.create({
                user_id: doctorUser._id,
                type: NotificationType.SYSTEM_ANNOUNCEMENT,
                title: 'Read me doctor',
                message: 'Mark this one as read',
                is_read: false,
            });

            const response = await api.patch(`/api/doctors/notifications/${created._id}/read`, {}, {
                headers: { Authorization: `Bearer ${doctorToken}` }
            });

            expect(response.status).toBe(200);
            expect(response.data.success).toBe(true);

            const fresh = await Notification.findById(created._id);
            expect(fresh?.is_read).toBe(true);
        });

        const probeSseStream = (path: string, headers: Record<string, string> = {}) =>
            new Promise<{ statusCode: number; contentType: string | undefined }>((resolve, reject) => {
                const req = http.get(`${baseURL}${path}`, { headers }, (res) => {
                    const statusCode = res.statusCode ?? 0;
                    const contentType = res.headers['content-type'];
                    res.destroy();
                    resolve({ statusCode, contentType });
                });
                req.on('error', reject);
            });

        test('should return unread count and mark all notifications as read', async () => {
            await Notification.create([
                {
                    user_id: doctorUser._id,
                    type: NotificationType.SYSTEM_ANNOUNCEMENT,
                    title: 'Unread 1',
                    message: 'First unread',
                    is_read: false,
                },
                {
                    user_id: doctorUser._id,
                    type: NotificationType.SYSTEM_ANNOUNCEMENT,
                    title: 'Unread 2',
                    message: 'Second unread',
                    is_read: false,
                },
            ]);

            const countRes = await api.get('/api/doctors/notifications/unread-count', {
                headers: { Authorization: `Bearer ${doctorToken}` }
            });
            expect(countRes.status).toBe(200);
            expect(countRes.data.data.unread_count).toBe(2);

            const markAllRes = await api.patch('/api/doctors/notifications/read-all', {}, {
                headers: { Authorization: `Bearer ${doctorToken}` }
            });
            expect(markAllRes.status).toBe(200);
            expect(markAllRes.data.data.marked_count).toBe(2);

            const countAfter = await api.get('/api/doctors/notifications/unread-count', {
                headers: { Authorization: `Bearer ${doctorToken}` }
            });
            expect(countAfter.status).toBe(200);
            expect(countAfter.data.data.unread_count).toBe(0);
        });

        test('should connect SSE stream with Bearer token and single-use stream ticket, and reject ticket replay', async () => {
            const loginResponse = await api.post('/api/auth/login', {
                login_id: 'doctor001',
                password: 'doctor123'
            });
            const token = loginResponse.data.data.token;

            // Active session connects via Authorization: Bearer
            const bearerProbe = await probeSseStream('/api/doctors/notifications/stream', {
                Authorization: `Bearer ${token}`,
            });
            expect(bearerProbe.statusCode).toBe(200);
            expect(bearerProbe.contentType).toContain('text/event-stream');

            // Mint a single-use ticket and connect via ?ticket=
            const ticketRes = await api.post('/api/doctors/notifications/stream-ticket', {}, {
                headers: { Authorization: `Bearer ${token}` },
            });
            expect(ticketRes.status).toBe(200);
            const ticket = ticketRes.data.data.ticket;
            expect(typeof ticket).toBe('string');

            const ticketProbe = await probeSseStream(`/api/doctors/notifications/stream?ticket=${encodeURIComponent(ticket)}`);
            expect(ticketProbe.statusCode).toBe(200);
            expect(ticketProbe.contentType).toContain('text/event-stream');

            // Replaying the consumed ticket must fail with 401
            const replayRes = await api.get(`/api/doctors/notifications/stream?ticket=${encodeURIComponent(ticket)}`);
            expect(replayRes.status).toBe(401);
            expect(replayRes.data.success).toBe(false);
        });

        test('should reject notification stream with a revoked session token via Bearer and stream ticket', async () => {
            const loginResponse = await api.post('/api/auth/login', {
                login_id: 'doctor001',
                password: 'doctor123'
            });
            const token = loginResponse.data.data.token;

            // Verify active session connects before logout
            const activeProbe = await probeSseStream('/api/doctors/notifications/stream', {
                Authorization: `Bearer ${token}`,
            });
            expect(activeProbe.statusCode).toBe(200);

            // Mint a ticket before revoking the session
            const ticketRes = await api.post('/api/doctors/notifications/stream-ticket', {}, {
                headers: { Authorization: `Bearer ${token}` },
            });
            expect(ticketRes.status).toBe(200);
            const preLogoutTicket = ticketRes.data.data.ticket;

            await api.post('/api/auth/logout', {}, {
                headers: { Authorization: `Bearer ${token}` }
            });

            const bearerResponse = await api.get('/api/doctors/notifications/stream', {
                headers: { Authorization: `Bearer ${token}` }
            });
            expect(bearerResponse.status).toBe(401);
            expect(bearerResponse.data.success).toBe(false);

            const ticketResponse = await api.get(`/api/doctors/notifications/stream?ticket=${encodeURIComponent(preLogoutTicket)}`);
            expect(ticketResponse.status).toBe(401);
            expect(ticketResponse.data.success).toBe(false);
        });

        test('should reject notification stream with a rotated session token via Bearer and stream ticket', async () => {
            const loginResponse = await api.post('/api/auth/login', {
                login_id: 'doctor001',
                password: 'doctor123'
            });
            const token = loginResponse.data.data.token;
            const refreshToken = loginResponse.data.data.refresh_token;

            // Verify active session connects before rotation
            const activeProbe = await probeSseStream('/api/doctors/notifications/stream', {
                Authorization: `Bearer ${token}`,
            });
            expect(activeProbe.statusCode).toBe(200);

            const ticketRes = await api.post('/api/doctors/notifications/stream-ticket', {}, {
                headers: { Authorization: `Bearer ${token}` },
            });
            expect(ticketRes.status).toBe(200);
            const preRefreshTicket = ticketRes.data.data.ticket;

            const refreshResponse = await api.post('/api/auth/refresh', {
                refresh_token: refreshToken,
            });
            expect(refreshResponse.status).toBe(200);

            const bearerResponse = await api.get('/api/doctors/notifications/stream', {
                headers: { Authorization: `Bearer ${token}` }
            });
            expect(bearerResponse.status).toBe(401);
            expect(bearerResponse.data.success).toBe(false);

            const ticketResponse = await api.get(`/api/doctors/notifications/stream?ticket=${encodeURIComponent(preRefreshTicket)}`);
            expect(ticketResponse.status).toBe(401);
            expect(ticketResponse.data.success).toBe(false);
        });
    });

    describe('File Upload Routes - S3/Filebase Integration', () => {
        let uploadedReportKey: string;
        let uploadedProfilePicKey: string;
        let reportId: string;

        const deleteS3Object = async (key: string) => {
            if (!key) return;
            try {
                await client.send(new DeleteObjectCommand({
                    Bucket: config.bucketName,
                    Key: key
                }));
            } catch (error) {
                console.error('Failed to delete S3 object:', key, error);
            }
        };

        afterAll(async () => {
            // Cleanup all uploaded files from S3
            await deleteS3Object(uploadedReportKey);
            await deleteS3Object(uploadedProfilePicKey);
        });

        describe('POST /api/doctors/profile-pic', () => {
            test('should upload profile picture and return success', async () => {
                // Create a simple test image buffer (1x1 PNG)
                const imageBuffer = Buffer.from(
                    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
                    'base64'
                );

                const FormData = require('form-data');
                const form = new FormData();
                form.append('file', imageBuffer, {
                    filename: 'test-profile.png',
                    contentType: 'image/png'
                });

                const response = await api.post('/api/doctors/profile-pic', form, {
                    headers: {
                        Authorization: `Bearer ${doctorToken}`,
                        ...form.getHeaders()
                    }
                });

                expect(response.status).toBe(200);
                expect(response.data.success).toBe(true);
                expect(response.data.message).toBe('Profile Picture successfully changed');

                // Verify the profile was updated in DB
                const updatedDoctor = await User.findById(doctorUser._id).populate('profile_id');
                const doctorProfile = updatedDoctor.profile_id as any;
                if (doctorProfile?.profile_picture_url) {
                    uploadedProfilePicKey = doctorProfile.profile_picture_url;
                }
                expect(uploadedProfilePicKey).toContain(`hospitals/${primaryHospital._id.toString()}/profiles/${doctorUser._id.toString()}/`);
            });

            test('should fail with invalid file type', async () => {
                const textBuffer = Buffer.from('This is not an image');
                const FormData = require('form-data');
                const form = new FormData();
                form.append('file', textBuffer, {
                    filename: 'test.txt',
                    contentType: 'text/plain'
                });

                const response = await api.post('/api/doctors/profile-pic', form, {
                    headers: {
                        Authorization: `Bearer ${doctorToken}`,
                        ...form.getHeaders()
                    }
                });

                expect(response.status).toBe(400);
                expect(response.data.success).toBe(false);
                expect(response.data.message).toContain('Invalid file type');
            });

            test('should fail without file', async () => {
                const response = await api.post('/api/doctors/profile-pic', {}, {
                    headers: { Authorization: `Bearer ${doctorToken}` }
                });

                expect(response.status).toBe(400);
                expect(response.data.success).toBe(false);
            });

            test('should fail without authentication', async () => {
                const response = await api.post('/api/doctors/profile-pic', {});

                expect(response.status).toBe(401);
                expect(response.data.success).toBe(false);
            });
        });

        describe('GET /api/doctors/profile (with profile picture)', () => {
            test('should return profile with presigned URL for profile picture', async () => {
                const response = await api.get('/api/doctors/profile', {
                    headers: { Authorization: `Bearer ${doctorToken}` }
                });

                expect(response.status).toBe(200);
                expect(response.data.success).toBe(true);
                expect(response.data.data.doctor).toBeDefined();
                expect(response.data.data.patients_count).toBeDefined();
                expect(response.data.data.doctor.password).toBeUndefined();
                expect(response.data.data.doctor.salt).toBeUndefined();
                expect(response.data.data.doctor.password_history).toBeUndefined();
                expect(response.data.data.doctor.admin_mfa).toBeUndefined();

                // If profile picture exists, verify it's a presigned URL
                const profilePictureUrl = response.data.data.doctor?.profile_id?.profile_picture_url;
                if (profilePictureUrl) {
                    expect(profilePictureUrl).toContain('https://');
                    expect(profilePictureUrl).toContain('X-Amz-Algorithm');
                    expect(profilePictureUrl).toContain('X-Amz-Signature');
                }
            });
        });

        describe('GET /api/doctors/patients/:op_num/reports/:report_id', () => {
            beforeAll(async () => {
                // Upload a test report first via patient route or directly
                const { uploadFile } = require('@alias/utils/fileUpload');
                const testPdfBuffer = Buffer.from('%PDF-1.4 test content');

                const mockFile = {
                    buffer: testPdfBuffer,
                    originalname: 'test-report.pdf',
                    mimetype: 'application/pdf'
                } as Express.Multer.File;

                uploadedReportKey = (await uploadFile('uploads', mockFile)).key;

                // Add report to patient profile
                const patient = await PatientProfile.findById(patientProfile._id);
                patient.inr_history.push({
                    test_date: new Date('2024-02-15'),
                    inr_value: 2.8,
                    is_critical: false,
                    uploaded_at: new Date('2024-02-15T00:00:00.000Z'),
                    file_url: uploadedReportKey,
                    notes: 'Test report'
                });
                await patient.save();

                // Get the report ID
                const updatedPatient = await PatientProfile.findById(patientProfile._id);
                reportId = updatedPatient.inr_history[updatedPatient.inr_history.length - 1]._id.toString();
            });

            test('should get report with presigned download URL', async () => {
                const response = await api.get(`/api/doctors/patients/PAT001/reports/${reportId}`, {
                    headers: { Authorization: `Bearer ${doctorToken}` }
                });

                expect(response.status).toBe(200);
                expect(response.data.success).toBe(true);
                expect(response.data.message).toBe('Report fetched successfully');
                expect(response.data.data.report).toBeDefined();

                const report = response.data.data.report;
                expect(report._id).toBe(reportId);
                expect(report.inr_value).toBe(2.8);
                expect(report.file_url).toBeDefined();

                // Verify it's a presigned URL
                expect(report.file_url).toContain('https://');
                expect(report.file_url).toContain('X-Amz-Algorithm');
                expect(report.file_url).toContain('X-Amz-Signature');
                expect(report.file_url).toContain('X-Amz-Credential');

                // The presigned URL should be downloadable
                expect(report.file_url).not.toBe(uploadedReportKey);
            });

            test('should fail with invalid report_id', async () => {
                const invalidId = new mongoose.Types.ObjectId().toString();
                const response = await api.get(`/api/doctors/patients/PAT001/reports/${invalidId}`, {
                    headers: { Authorization: `Bearer ${doctorToken}` }
                });

                expect(response.status).toBe(404);
                expect(response.data.success).toBe(false);
                expect(response.data.message).toBe('Report not found');
            });

            test('should fail with malformed report_id', async () => {
                const response = await api.get('/api/doctors/patients/PAT001/reports/invalid-id', {
                    headers: { Authorization: `Bearer ${doctorToken}` }
                });

                expect(response.status).toBe(400);
                expect(response.data.success).toBe(false);
                expect(response.data.message).toBe('Validation failed');
                expect(response.data.data.errors).toEqual(expect.arrayContaining([
                    expect.objectContaining({ message: expect.stringMatching(/report_id.*ObjectId/i) }),
                ]));
            });

            test('should fail when accessing another doctor\'s patient report', async () => {
                const response = await api.get(`/api/doctors/patients/PAT001/reports/${reportId}`, {
                    headers: { Authorization: `Bearer ${secondDoctorToken}` }
                });

                expect(response.status).toBe(403);
                expect(response.data.success).toBe(false);
                expect(response.data.message).toContain('Unauthorized');
            });

            test('should fail with non-existent patient', async () => {
                const response = await api.get(`/api/doctors/patients/INVALID001/reports/${reportId}`, {
                    headers: { Authorization: `Bearer ${doctorToken}` }
                });

                expect(response.status).toBe(404);
                expect(response.data.success).toBe(false);
                expect(response.data.message).toBe('Patient not found');
            });

            test('should fail without authentication', async () => {
                const response = await api.get(`/api/doctors/patients/PAT001/reports/${reportId}`);

                expect(response.status).toBe(401);
                expect(response.data.success).toBe(false);
            });
        });
    });

    describe('Doctor Portal clinical safety, audit, role isolation, and resilience', () => {
        test('should reject PATIENT and ADMIN tokens on doctor routes with 403', async () => {
            const patientLogin = await api.post('/api/auth/login', {
                login_id: 'PAT001',
                password: '9876543210',
            });
            expect(patientLogin.status).toBe(200);
            const patientToken = patientLogin.data.data.token;

            const patientRes = await api.get('/api/doctors/patients', {
                headers: { Authorization: `Bearer ${patientToken}` },
            });
            expect(patientRes.status).toBe(403);

            const adminProfile = await AdminProfile.create({
                name: 'Isolation Admin',
                admin_role: 'hospital_admin',
                hospital_id: primaryHospital._id,
            });
            const adminUser = await User.create({
                login_id: 'isolation-admin@example.com',
                password: 'AdminPassword1!',
                user_type: 'ADMIN',
                user_type_model: 'AdminProfile',
                profile_id: adminProfile._id,
                is_active: true,
            });
            try {
                const adminLogin = await api.post('/api/auth/login', {
                    login_id: 'isolation-admin@example.com',
                    password: 'AdminPassword1!',
                });
                if (adminLogin.status === 200 && adminLogin.data?.data?.token) {
                    const adminRes = await api.get('/api/doctors/patients', {
                        headers: { Authorization: `Bearer ${adminLogin.data.data.token}` },
                    });
                    expect(adminRes.status).toBe(403);
                }
            } finally {
                await User.deleteOne({ _id: adminUser._id });
                await AdminProfile.deleteOne({ _id: adminProfile._id });
            }
        });

        test('should update patient instructions and persist a CONFIG_UPDATE audit log', async () => {
            await AuditLog.deleteMany({ user_id: doctorUser._id, action: AuditAction.CONFIG_UPDATE });

            const response = await api.put('/api/doctors/patients/PAT001/instructions', {
                instructions: ['Take after dinner', 'Avoid green leafy vegetables in excess'],
            }, {
                headers: { Authorization: `Bearer ${doctorToken}` },
            });

            expect(response.status).toBe(200);
            expect(response.data.success).toBe(true);
            expect(response.data.data.patient.medical_config.instructions).toEqual([
                'Take after dinner',
                'Avoid green leafy vegetables in excess',
            ]);
            expect(response.headers['cache-control']).toBe('no-store');

            const audit = await AuditLog.findOne({
                user_id: doctorUser._id,
                action: AuditAction.CONFIG_UPDATE,
                'metadata.field': 'instructions',
            }).lean();
            expect(audit).toBeTruthy();
            expect(String(audit?.actor_hospital_id)).toBe(String(primaryHospital._id));
            expect(audit?.actor_role).toBe('DOCTOR');
        });

        test('should reject single-bound target_inr and excessive daily dosage', async () => {
            const badInr = await api.post('/api/doctors/patients', {
                name: 'Bad INR Patient',
                op_num: 'PAT_BAD_INR',
                age: 50,
                gender: 'Male',
                contact_no: '9876543219',
                target_inr_min: 3.5,
                kin_contact_number: '9876543218',
            }, {
                headers: { Authorization: `Bearer ${doctorToken}` },
            });
            expect(badInr.status).toBe(400);

            const badDose = await api.put('/api/doctors/patients/PAT001/dosage', {
                prescription: { monday: 101, tuesday: 0, wednesday: 0, thursday: 0, friday: 0, saturday: 0, sunday: 0 },
            }, {
                headers: { Authorization: `Bearer ${doctorToken}` },
            });
            expect(badDose.status).toBe(400);
        });

        test('should reject self-reassignment with 400 and notify receiving doctor on valid reassignment', async () => {
            const selfRes = await api.patch('/api/doctors/patients/PAT001/reassign', {
                new_doctor_id: 'doctor001',
            }, {
                headers: { Authorization: `Bearer ${doctorToken}` },
            });
            expect(selfRes.status).toBe(400);
            expect(selfRes.data.message).toMatch(/already assigned/i);

            await Notification.deleteMany({ user_id: secondDoctorUser._id, type: NotificationType.PATIENT_REASSIGNED });
            await AuditLog.deleteMany({ user_id: doctorUser._id, action: AuditAction.PATIENT_REASSIGN });

            const reassignRes = await api.patch('/api/doctors/patients/PAT001/reassign', {
                new_doctor_id: 'doctor002',
            }, {
                headers: { Authorization: `Bearer ${doctorToken}` },
            });
            expect(reassignRes.status).toBe(200);

            const receivingNotif = await Notification.findOne({
                user_id: secondDoctorUser._id,
                type: NotificationType.PATIENT_REASSIGNED,
            }).lean();
            expect(receivingNotif).toBeTruthy();

            const audit = await AuditLog.findOne({
                user_id: doctorUser._id,
                action: AuditAction.PATIENT_REASSIGN,
                success: true,
            }).lean();
            expect(audit).toBeTruthy();
            expect(String(audit?.actor_hospital_id)).toBe(String(primaryHospital._id));
            expect(audit?.actor_role).toBe('DOCTOR');

            // Reassign back to doctor001 so subsequent tests see original ownership
            const revertRes = await api.patch('/api/doctors/patients/PAT001/reassign', {
                new_doctor_id: 'doctor001',
            }, {
                headers: { Authorization: `Bearer ${secondDoctorToken}` },
            });
            expect(revertRes.status).toBe(200);
        });

        test('should preserve original reviewed_at and reviewed_by when mark_reviewed is sent on an already-reviewed report', async () => {
            const originalReviewedAt = new Date('2025-01-10T10:00:00.000Z');
            const patient = await PatientProfile.findById(patientProfile._id);
            patient.inr_history.push({
                test_date: new Date('2025-01-09T00:00:00.000Z'),
                inr_value: 2.5,
                is_critical: false,
                review_status: 'reviewed',
                reviewed_at: originalReviewedAt,
                reviewed_by: secondDoctorUser._id,
            });
            await patient.save();
            const addedReport = patient.inr_history[patient.inr_history.length - 1];

            const res = await api.put(`/api/doctors/patients/PAT001/reports/${addedReport._id}`, {
                mark_reviewed: true,
                notes: 'Follow-up note',
            }, {
                headers: { Authorization: `Bearer ${doctorToken}` },
            });
            expect(res.status).toBe(200);
            expect(new Date(res.data.data.report.reviewed_at).toISOString()).toBe(originalReviewedAt.toISOString());
            expect(String(res.data.data.report.reviewed_by)).toBe(String(secondDoctorUser._id));
            expect(res.data.data.report.notes).toBe('Follow-up note');
        });

        test('should return accurate 409 status message when mutating a Discharged patient', async () => {
            await PatientProfile.findByIdAndUpdate(patientProfile._id, { account_status: 'Discharged' });
            try {
                const res = await api.put('/api/doctors/patients/PAT001/instructions', {
                    instructions: ['Should fail'],
                }, {
                    headers: { Authorization: `Bearer ${doctorToken}` },
                });
                expect(res.status).toBe(409);
                expect(res.data.message).toContain('Discharged');
            } finally {
                await PatientProfile.findByIdAndUpdate(patientProfile._id, { account_status: 'Active' });
            }
        });

        test('should degrade missing FileAsset 404 to null in viewPatient, getProfile, and getReports?include_urls=true', async () => {
            const missingAssetId = new mongoose.Types.ObjectId();
            const prevPatientPicUrl = (await PatientProfile.findById(patientProfile._id).lean())?.profile_picture_url;
            const prevPatientAssetId = (await PatientProfile.findById(patientProfile._id).lean())?.profile_picture_file_asset_id;
            const prevDoctorPicUrl = (await DoctorProfile.findById(doctorProfile._id).lean())?.profile_picture_url;
            const prevDoctorAssetId = (await DoctorProfile.findById(doctorProfile._id).lean())?.profile_picture_file_asset_id;

            await PatientProfile.findByIdAndUpdate(patientProfile._id, {
                profile_picture_url: 'hospitals/missing/profile.png',
                profile_picture_file_asset_id: missingAssetId,
                $push: {
                    inr_history: {
                        test_date: new Date('2025-02-01T00:00:00.000Z'),
                        inr_value: 2.6,
                        file_url: 'hospitals/missing/report.pdf',
                        file_asset_id: missingAssetId,
                    },
                },
            });
            await DoctorProfile.findByIdAndUpdate(doctorProfile._id, {
                profile_picture_url: 'hospitals/missing/doc.png',
                profile_picture_file_asset_id: missingAssetId,
            });

            try {
                const viewRes = await api.get('/api/doctors/patients/PAT001', {
                    headers: { Authorization: `Bearer ${doctorToken}` },
                });
                expect(viewRes.status).toBe(200);
                expect(viewRes.data.data.patient.profile_picture_url).toBeNull();

                const profileRes = await api.get('/api/doctors/profile', {
                    headers: { Authorization: `Bearer ${doctorToken}` },
                });
                expect(profileRes.status).toBe(200);
                expect(profileRes.data.data.doctor.profile_id.profile_picture_url).toBeNull();

                const reportsRes = await api.get('/api/doctors/patients/PAT001/reports?include_urls=true', {
                    headers: { Authorization: `Bearer ${doctorToken}` },
                });
                expect(reportsRes.status).toBe(200);
                const degraded = reportsRes.data.data.inr_history.find((r: any) => String(r.file_asset_id) === String(missingAssetId));
                expect(degraded).toBeTruthy();
                expect(degraded.file_url).toBeNull();
            } finally {
                await PatientProfile.findByIdAndUpdate(patientProfile._id, {
                    profile_picture_url: prevPatientPicUrl,
                    profile_picture_file_asset_id: prevPatientAssetId,
                    $pull: { inr_history: { file_asset_id: missingAssetId } },
                });
                await DoctorProfile.findByIdAndUpdate(doctorProfile._id, {
                    profile_picture_url: prevDoctorPicUrl,
                    profile_picture_file_asset_id: prevDoctorAssetId,
                });
            }
        });

        test('should not reset phone_verification when legacy 10-digit contact matches normalized +91 and should support clearing contact_number', async () => {
            await DoctorProfile.findByIdAndUpdate(doctorProfile._id, {
                contact_number: '9876543210',
                phone_verification: { status: 'VERIFIED', verified_at: new Date() },
            });

            const samePhoneRes = await api.put('/api/doctors/profile', {
                contact_number: '+919876543210',
            }, {
                headers: { Authorization: `Bearer ${doctorToken}` },
            });
            expect(samePhoneRes.status).toBe(200);
            const afterSame = await DoctorProfile.findById(doctorProfile._id).lean();
            expect(afterSame?.phone_verification?.status).toBe('VERIFIED');

            const clearRes = await api.put('/api/doctors/profile', {
                contact_number: '',
            }, {
                headers: { Authorization: `Bearer ${doctorToken}` },
            });
            expect(clearRes.status).toBe(200);
            const afterClear = await DoctorProfile.findById(doctorProfile._id).lean();
            expect(afterClear?.contact_number).toBe('');
            expect(afterClear?.phone_verification?.status).toBe('PENDING');
        });
    });
});
