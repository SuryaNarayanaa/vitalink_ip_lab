import axios, { AxiosInstance } from 'axios';
import { GenericContainer, StartedTestContainer } from 'testcontainers';
import mongoose from 'mongoose';
import app from '@alias/app';
import { User, DoctorProfile, PatientProfile, Notification, Hospital, FileAsset } from '@alias/models';
import { FileAssetStatus } from '@alias/models/fileasset.model';
import { NotificationType } from '@alias/models/notification.model';
import { Server } from 'http';

describe('Patient Routes', () => {
    let mongoContainer: StartedTestContainer;
    let server: Server;
    let api: AxiosInstance;
    let baseURL: string;
    let patientToken: string;
    let patientUser: any;
    let patientProfile: any;
    let doctorProfile: any;
    let doctorUser: any;
    let primaryHospital: any;

    beforeAll(async () => {
        mongoContainer = await new GenericContainer('mongo:7.0')
            .withExposedPorts(27017)
            .start();
        const mongoUri = `mongodb://${mongoContainer.getHost()}:${mongoContainer.getMappedPort(27017)}/test`;
        await mongoose.connect(mongoUri);

        server = app.listen(0);
        const address = server.address();
        const port = typeof address === 'object' && address !== null ? address.port : 3000;
        baseURL = `http://localhost:${port}`;
        api = axios.create({ baseURL, validateStatus: () => true });

        primaryHospital = await Hospital.create({
            code: 'PATIENT_TEST_TENANT',
            name: 'Patient Test Hospital',
            location: 'Coimbatore',
            admin_email: 'patient-tests@example.com'
        });

        doctorProfile = await DoctorProfile.create({
            name: 'Dr. Test Doctor',
            department: 'Cardiology',
            contact_number: '1234567890',
            hospital_id: primaryHospital._id,
            phone_verification: {
                status: 'VERIFIED',
                verified_at: new Date()
            }
        });

        doctorUser = await User.create({
            login_id: 'patient-suite-doctor',
            password: 'Doctor123!',
            user_type: 'DOCTOR',
            profile_id: doctorProfile._id,
            is_active: true,
        });

        const therapyStartDate = new Date('2024-01-01');
        patientProfile = await PatientProfile.create({
            assigned_doctor_id: doctorUser._id,
            hospital_id: primaryHospital._id,
            demographics: {
                name: 'Test Patient',
                age: 45,
                gender: 'Male',
                phone: '9876543210',
                phone_verification: {
                    status: 'VERIFIED',
                    verified_at: new Date()
                },
                next_of_kin: {
                    name: 'Emergency Contact',
                    relation: 'Spouse',
                    phone: '9876543211'
                }
            },
            medical_config: {
                therapy_drug: 'Warfarin',
                therapy_start_date: therapyStartDate,
                target_inr: { min: 2.0, max: 3.0 }
            },
            weekly_dosage: {
                monday: 5,
                tuesday: 5,
                wednesday: 5,
                thursday: 5,
                friday: 5,
                saturday: 0,
                sunday: 0
            },
            medical_history: [{
                diagnosis: 'Atrial Fibrillation',
                duration_value: 2,
                duration_unit: 'Years'
            }]
        });

        patientUser = await User.create({
            login_id: 'patient001',
            password: 'patient123',
            user_type: 'PATIENT',
            profile_id: patientProfile._id,
            is_active: true
        });

        const patientLoginResponse = await api.post('/api/auth/login', {
            login_id: 'patient001',
            password: 'patient123'
        });
        patientToken = patientLoginResponse.data.data.token;
    }, 120000);

    afterAll(async () => {
        await mongoose.connection.dropDatabase();
        await mongoose.connection.close();
        await mongoContainer.stop();
        await new Promise<void>((resolve, reject) => {
            server.close((error) => error ? reject(error) : resolve());
        });
    });

    describe('GET /api/patient/profile', () => {
        test('should get patient profile successfully', async () => {
            const response = await api.get('/api/patient/profile', {
                headers: { Authorization: `Bearer ${patientToken}` }
            });
            expect(response.status).toBe(200);
            expect(response.data.success).toBe(true);
            expect(response.data.data.patient).toBeDefined();
            expect(response.data.data.patient.user_type).toBe('PATIENT');
            expect(response.data.data.patient.profile_id).toBeDefined();
            expect(response.data.data.patient.profile_id.demographics.name).toBe('Test Patient');
            expect(response.data.data.patient.password).toBeUndefined();
            expect(response.data.data.patient.salt).toBeUndefined();
            expect(response.data.data.patient.password_history).toBeUndefined();
            expect(response.data.data.patient.admin_mfa).toBeUndefined();
            expect(response.data.data.patient.security_version).toBeUndefined();
            expect(response.data.data.patient.profile_id.file_operation_leases).toBeUndefined();
            expect(response.data.data.patient.profile_id.file_purge).toBeUndefined();
            expect(response.data.data.patient.profile_id.assigned_doctor_fence).toBeUndefined();
            expect(response.headers['cache-control']).toBe('no-store');
        });

        test('home returns care and trend data without file references, dose logs or update queries', async () => {
            const reportId = new mongoose.Types.ObjectId();
            await PatientProfile.updateOne({ _id: patientProfile._id }, { $push: {
                inr_history: { _id: reportId, test_date: new Date(), inr_value: 2.8, notes: 'Chart detail',
                    file_url: 'private/report.pdf', file_asset_id: new mongoose.Types.ObjectId() },
            } });
            try {
                const response = await api.get('/api/patient/profile?view=home', {
                    headers: { Authorization: 'Bearer ' + patientToken },
                });
                expect(response.status).toBe(200);
                expect(response.headers['cache-control']).toBe('no-store');
                const { patient, doctor_updates, today_dose } = response.data.data;
                expect(doctor_updates).toBeUndefined();
                expect(today_dose).toBeDefined();
                expect(typeof today_dose.date).toBe('string');
                expect(['pending', 'taken', 'not_scheduled', 'unknown']).toContain(today_dose.state);
                expect(typeof today_dose.amount).toBe('number');
                expect(typeof today_dose.timezone).toBe('string');
                expect(patient.login_id).toBe('patient001');
                expect(patient.password).toBeUndefined();
                const profile = patient.profile_id;
                expect(profile.assigned_doctor_id.profile_id.name).toBe('Dr. Test Doctor');
                expect(Object.keys(profile.assigned_doctor_id.profile_id).sort()).toEqual(['_id', 'hospital_id', 'name']);
                expect(Object.keys(profile.assigned_doctor_id).sort()).toEqual(['_id', 'profile_id', 'user_type_model']);
                expect(profile._id).toBe(String(patientProfile._id));
                expect(profile.account).toBeUndefined();
                expect(profile.doctor).toBeUndefined();
                expect(profile.doctorProfile).toBeUndefined();
                expect(profile.medical_config.target_inr).toMatchObject({ min: 2, max: 3 });
                expect(profile.medical_config.taken_doses).toBeUndefined();
                expect(profile.medical_history).toBeUndefined();
                expect(profile.weekly_dosage.monday).toBe(5);
                expect(profile.inr_history[0]).toMatchObject({ _id: String(reportId), inr_value: 2.8, notes: 'Chart detail' });
                expect(profile.inr_history[0].file_url).toBeUndefined();
                expect(profile.inr_history[0].file_asset_id).toBeUndefined();
            } finally {
                await PatientProfile.updateOne({ _id: patientProfile._id }, { $pull: { inr_history: { _id: reportId } } });
            }
        });

        test('home retains the patient when the assigned doctor is missing', async () => {
            await PatientProfile.updateOne({ _id: patientProfile._id }, { $set: { assigned_doctor_id: new mongoose.Types.ObjectId() } });
            try {
                const response = await api.get('/api/patient/profile?view=home', {
                    headers: { Authorization: 'Bearer ' + patientToken },
                });
                expect(response.status).toBe(200);
                expect(response.data.data.patient.profile_id.assigned_doctor_id).toBeNull();
            } finally {
                await PatientProfile.updateOne({ _id: patientProfile._id }, { $set: { assigned_doctor_id: doctorUser._id } });
            }
        });

        test('should degrade a missing profile picture FileAsset to null instead of failing profile load', async () => {
            const missingAssetId = new mongoose.Types.ObjectId();
            const originalUrl = patientProfile.profile_picture_url;
            const originalAssetId = patientProfile.profile_picture_file_asset_id;
            await PatientProfile.updateOne(
                { _id: patientProfile._id },
                {
                    $set: {
                        profile_picture_url: 'hospitals/test/profiles/missing.png',
                        profile_picture_file_asset_id: missingAssetId,
                    },
                },
            );
            try {
                const response = await api.get('/api/patient/profile', {
                    headers: { Authorization: `Bearer ${patientToken}` },
                });
                expect(response.status).toBe(200);
                expect(response.data.data.patient.profile_id.profile_picture_url).toBeNull();
            } finally {
                await PatientProfile.updateOne(
                    { _id: patientProfile._id },
                    originalUrl
                        ? { $set: { profile_picture_url: originalUrl, profile_picture_file_asset_id: originalAssetId } }
                        : { $unset: { profile_picture_url: 1, profile_picture_file_asset_id: 1 } },
                );
            }
        });

        test('should enforce role isolation and reject doctor access to patient routes with 403', async () => {
            const doctorLogin = await api.post('/api/auth/login', {
                login_id: 'patient-suite-doctor',
                password: 'Doctor123!',
            });
            expect(doctorLogin.status).toBe(200);
            const doctorToken = doctorLogin.data.data.token;

            const response = await api.get('/api/patient/profile', {
                headers: { Authorization: `Bearer ${doctorToken}` },
            });
            expect(response.status).toBe(403);
        });

        test('should include populated doctor profile', async () => {
            const response = await api.get('/api/patient/profile', {
                headers: { Authorization: `Bearer ${patientToken}` }
            });
            expect(response.status).toBe(200);
            expect(response.data.data.patient.profile_id.assigned_doctor_id).toBeDefined();
            const assignedDoctor = response.data.data.patient.profile_id.assigned_doctor_id;
            expect(assignedDoctor.password).toBeUndefined();
            expect(assignedDoctor.salt).toBeUndefined();
            expect(assignedDoctor.admin_mfa).toBeUndefined();
        });

        test('should deny a populated doctor profile picture from another hospital', async () => {
            const patientHospital = await Hospital.create({
                code: `PAT_${Date.now()}`, name: 'Patient Hospital', location: 'A', admin_email: `a-${Date.now()}@example.com`
            });
            const doctorHospital = await Hospital.create({
                code: `DOC_${Date.now()}`, name: 'Doctor Hospital', location: 'B', admin_email: `b-${Date.now()}@example.com`
            });
            const foreignDoctorProfile = await DoctorProfile.create({
                name: 'Foreign Doctor', hospital_id: doctorHospital._id, profile_picture_url: 'legacy/foreign-doctor.jpg'
            });
            const foreignDoctor = await User.create({
                login_id: `foreign-doctor-${Date.now()}`,
                password: 'Doctor123!',
                user_type: 'DOCTOR',
                profile_id: foreignDoctorProfile._id,
                is_active: true,
            });
            const originalDoctorId = patientProfile.assigned_doctor_id;
            const originalHospitalId = patientProfile.hospital_id;
            patientProfile.assigned_doctor_id = foreignDoctor._id;
            patientProfile.hospital_id = patientHospital._id;
            await patientProfile.save();

            const response = await api.get('/api/patient/profile', {
                headers: { Authorization: `Bearer ${patientToken}` }
            });

            const home = await api.get('/api/patient/profile?view=home', {
                headers: { Authorization: 'Bearer ' + patientToken },
            });
            patientProfile.assigned_doctor_id = originalDoctorId;
            patientProfile.hospital_id = originalHospitalId;
            await patientProfile.save();
            expect(response.status).toBe(403);
            expect(home.status).toBe(403);
            expect(response.data.message).toContain('Cross-tenant doctor profile access');
        });

        test('should fail without authentication', async () => {
            const response = await api.get('/api/patient/profile');

            expect(response.status).toBe(401);
            expect(response.data.success).toBe(false);
        });
    });

    describe('GET /api/patient/reports', () => {
        test('should get patient reports without presigned URLs by default', async () => {
            const patient = await PatientProfile.findById(patientProfile._id);
            patient.inr_history.push({
                test_date: new Date('2024-02-20'),
                inr_value: 3.0,
                is_critical: false,
                uploaded_at: new Date('2024-02-20T00:00:00.000Z'),
                file_url: 'uploads/test-patient-report/test123.pdf',
                notes: 'Test report for presigned URL'
            });
            await patient.save();

            const response = await api.get('/api/patient/reports', {
                headers: { Authorization: `Bearer ${patientToken}` }
            });

            expect(response.status).toBe(200);
            expect(response.headers['cache-control']).toBe('no-store');
            expect(response.data.data.report).toBeDefined();
            const reportWithFile = response.data.data.report.inr_history.find(
                (r: any) => r.notes === 'Test report for presigned URL'
            );
            expect(reportWithFile).toBeDefined();
            expect(reportWithFile.has_file).toBe(true);
            expect(reportWithFile.file_url).toBeNull();
            expect(response.data.data.report.health_logs).toBeDefined();
            expect(response.data.data.report.weekly_dosage).toBeDefined();
            expect(response.data.data.report.medical_config).toBeDefined();
        });

        test('should reject invalid include_urls query parameter', async () => {
            const response = await api.get('/api/patient/reports?include_urls=invalid', {
                headers: { Authorization: `Bearer ${patientToken}` },
            });
            expect(response.status).toBe(400);
            expect(response.data.success).toBe(false);
        });

        test('should get patient reports with presigned URLs when include_urls=true', async () => {
            // First add a report with file_url
            const patient = await PatientProfile.findById(patientProfile._id);
            patient.inr_history.push({
                test_date: new Date('2024-02-20'),
                inr_value: 3.0,
                is_critical: false,
                uploaded_at: new Date('2024-02-20T00:00:00.000Z'),
                file_url: 'uploads/test-patient-report/test123.pdf',
                notes: 'Test report for presigned URL'
            });
            await patient.save();

            const response = await api.get('/api/patient/reports', {
                headers: { Authorization: `Bearer ${patientToken}` },
                params: { include_urls: 'true' },
            });

            expect(response.status).toBe(200);
            expect(response.data.success).toBe(true);
            expect(response.data.data.report).toBeDefined();
            expect(response.data.data.report.inr_history).toBeDefined();
            expect(Array.isArray(response.data.data.report.inr_history)).toBe(true);

            // Verify that file_url is converted to presigned URL
            const reportWithFile = response.data.data.report.inr_history.find(
                (r: any) => r.notes === 'Test report for presigned URL'
            );
            expect(reportWithFile).toBeDefined();
            expect(reportWithFile.file_url).toContain('https://');
            expect(reportWithFile.file_url).toContain('X-Amz-Algorithm');
            expect(reportWithFile.file_url).toContain('X-Amz-Signature');
            // Should not be the raw S3 key
            expect(reportWithFile.file_url).not.toBe('uploads/test-patient-report/test123.pdf');

            expect(response.data.data.report.health_logs).toBeDefined();
            expect(response.data.data.report.weekly_dosage).toBeDefined();
            expect(response.data.data.report.medical_config).toBeDefined();
        });

        test('should fail without authentication', async () => {
            const response = await api.get('/api/patient/reports');

            expect(response.status).toBe(401);
            expect(response.data.success).toBe(false);
        });
    });

    describe('POST /api/patient/dosage', () => {
        test('pauses clinical writes but preserves safe reads during assignment conflict', async () => {
            const before = await PatientProfile.findById(patientProfile._id).lean();
            await PatientProfile.updateOne({ _id: patientProfile._id }, {
                $set: {
                    account_status: 'AssignmentConflict',
                    assignment_conflict: { detected_at: new Date(), reason: 'concurrent assignment review' },
                },
            });
            try {
                const write = await api.post('/api/patient/dosage', { date: '12-02-2026' }, {
                    headers: { Authorization: `Bearer ${patientToken}` },
                });
                const read = await api.get('/api/patient/profile', {
                    headers: { Authorization: `Bearer ${patientToken}` },
                });
                expect(write.status).toBe(409);
                expect(write.data.message).toMatch(/assignment is under review/i);
                expect(read.status).toBe(200);
                const after = await PatientProfile.findById(patientProfile._id).lean();
                expect(after?.medical_config?.taken_doses).toEqual(before?.medical_config?.taken_doses);
            } finally {
                await PatientProfile.updateOne({ _id: patientProfile._id }, {
                    $set: { account_status: 'Active' }, $unset: { assignment_conflict: 1 },
                });
            }
        });
        test('should log dosage with valid DD-MM-YYYY date', async () => {
            const response = await api.post('/api/patient/dosage', {
                date: '11-02-2026'
            }, {
                headers: { Authorization: `Bearer ${patientToken}` }
            });

            expect(response.status).toBe(200);
            expect(response.data.success).toBe(true);
            expect(response.data.data.patient.medical_config.taken_doses).toBeDefined();
            expect(Array.isArray(response.data.data.patient.medical_config.taken_doses)).toBe(true);
        });

        test('should add multiple dosages', async () => {
            const first = await api.post('/api/patient/dosage', {
                date: '12-02-2026'
            }, {
                headers: { Authorization: `Bearer ${patientToken}` }
            });
            expect(first.status).toBe(200);

            const second = await api.post('/api/patient/dosage', {
                date: '13-02-2026'
            }, {
                headers: { Authorization: `Bearer ${patientToken}` }
            });
            expect(second.status).toBe(200);

            const profile = await PatientProfile.findById(patientProfile._id).lean();
            // taken_doses stores UTC midnight Date values, not DD-MM-YYYY request strings
            const takenKeys = (profile?.medical_config?.taken_doses ?? []).map((d: any) => {
                const date = d instanceof Date ? d : new Date(d);
                const y = date.getUTCFullYear();
                const m = String(date.getUTCMonth() + 1).padStart(2, '0');
                const day = String(date.getUTCDate()).padStart(2, '0');
                return `${y}-${m}-${day}`;
            });
            expect(takenKeys).toEqual(expect.arrayContaining(['2026-02-12', '2026-02-13']));
        });

        test('should reject a date with no scheduled dose', async () => {
            const response = await api.post('/api/patient/dosage', {
                date: '15-02-2026'
            }, {
                headers: { Authorization: `Bearer ${patientToken}` }
            });

            expect(response.status).toBe(400);
            expect(response.data.message).toContain('No dose is scheduled');
        });

        test('should reject duplicate, future, and pre-therapy doses', async () => {
            const duplicate = await api.post('/api/patient/dosage', {
                date: '11-02-2026',
            }, { headers: { Authorization: `Bearer ${patientToken}` } });
            expect(duplicate.status).toBe(400);
            expect(duplicate.data.message).toContain('already been marked as taken');

            const future = await api.post('/api/patient/dosage', {
                date: '01-01-2099',
            }, { headers: { Authorization: `Bearer ${patientToken}` } });
            expect(future.status).toBe(400);
            expect(future.data.message).toContain('future dose');

            const preTherapy = await api.post('/api/patient/dosage', {
                date: '29-12-2023',
            }, { headers: { Authorization: `Bearer ${patientToken}` } });
            expect(preTherapy.status).toBe(400);
            expect(preTherapy.data.message).toContain('before therapy started');
        });

        test('should allow logging Day 1 dose when therapy_start_date has a non-midnight timestamp', async () => {
            const before = await PatientProfile.findById(patientProfile._id).lean();
            const originalStart = before?.medical_config?.therapy_start_date;
            const originalTaken = before?.medical_config?.taken_doses ?? [];
            const day1Timestamp = new Date('2026-02-09T14:30:00.000Z'); // Monday afternoon UTC

            await PatientProfile.updateOne(
                { _id: patientProfile._id },
                {
                    $set: {
                        'medical_config.therapy_start_date': day1Timestamp,
                        'medical_config.taken_doses': [],
                    },
                },
            );
            try {
                const response = await api.post('/api/patient/dosage', {
                    date: '09-02-2026',
                }, { headers: { Authorization: `Bearer ${patientToken}` } });
                expect(response.status).toBe(200);
                expect(response.data.success).toBe(true);
            } finally {
                await PatientProfile.updateOne(
                    { _id: patientProfile._id },
                    {
                        $set: {
                            'medical_config.therapy_start_date': originalStart,
                            'medical_config.taken_doses': originalTaken,
                        },
                    },
                );
            }
        });

        test('should reject unknown fields in dosage body', async () => {
            const response = await api.post('/api/patient/dosage', {
                date: '11-02-2026',
                extra_field: 'unexpected',
            }, { headers: { Authorization: `Bearer ${patientToken}` } });
            expect(response.status).toBe(400);
        });

        test('should fail with invalid date format', async () => {
            const response = await api.post('/api/patient/dosage', {
                date: '2026-02-15'
            }, {
                headers: { Authorization: `Bearer ${patientToken}` }
            });

            expect(response.status).toBe(400);
            expect(response.data.success).toBe(false);
        });

        test('should fail with missing date', async () => {
            const response = await api.post('/api/patient/dosage', {}, {
                headers: { Authorization: `Bearer ${patientToken}` }
            });

            expect(response.status).toBe(400);
            expect(response.data.success).toBe(false);
        });

        test('should fail without authentication', async () => {
            const response = await api.post('/api/patient/dosage', {
                date: '15-02-2026'
            });

            expect(response.status).toBe(401);
            expect(response.data.success).toBe(false);
        });
    });

    describe('GET /api/patient/missed-doses', () => {
        beforeAll(async () => {
            await PatientProfile.findByIdAndUpdate(patientProfile._id, {
                'medical_config.taken_doses': []
            });
        });

        test('should calculate missed doses correctly with therapy start date', async () => {
            const response = await api.get('/api/patient/missed-doses', {
                headers: { Authorization: `Bearer ${patientToken}` }
            });

            expect(response.status).toBe(200);
            expect(response.data.success).toBe(true);
            expect(response.data.data.recent_missed_doses).toBeDefined();
            expect(response.data.data.missed_doses).toBeDefined();
            expect(Array.isArray(response.data.data.recent_missed_doses)).toBe(true);
            expect(Array.isArray(response.data.data.missed_doses)).toBe(true);
        });

        test('should calculate missed doses based on weekly_dosage schedule', async () => {
            // Patient has dosage on: Monday (10mg), Tuesday (30mg), Thursday (20mg)
            // Set therapy start date to 14 days ago to ensure we have at least 2 weeks of data
            const before = await PatientProfile.findById(patientProfile._id).lean();
            const originalTherapyStart = before?.medical_config?.therapy_start_date;
            const originalWeeklyDosage = before?.weekly_dosage
                ? { ...before.weekly_dosage }
                : undefined;
            const originalTakenDoses = before?.medical_config?.taken_doses
                ? [...before.medical_config.taken_doses]
                : [];

            const now = new Date();
            const fourteenDaysAgo = new Date(Date.UTC(now.getUTCFullYear(), now.getUTCMonth(), now.getUTCDate() - 14));

            try {
                const updated = await PatientProfile.findByIdAndUpdate(
                    patientProfile._id,
                    {
                        'medical_config.therapy_start_date': fourteenDaysAgo,
                        'medical_config.taken_doses': [],
                        weekly_dosage: {
                            monday: 10,
                            tuesday: 30,
                            wednesday: 0,
                            thursday: 20,
                            friday: 0,
                            saturday: 0,
                            sunday: 0
                        }
                    },
                    { new: true }
                );

                // Verify update worked
                expect(updated?.weekly_dosage?.monday).toBe(10);
                expect(updated?.weekly_dosage?.tuesday).toBe(30);
                expect(updated?.weekly_dosage?.thursday).toBe(20);
                expect(updated?.medical_config?.therapy_start_date).toBeDefined();

                const response = await api.get('/api/patient/missed-doses', {
                    headers: { Authorization: `Bearer ${patientToken}` }
                });

                expect(response.status).toBe(200);
                const { recent_missed_doses, missed_doses } = response.data.data;

                // Over 14 days, should have at least 2 Mondays, 2 Tuesdays, 2 Thursdays = at least 6 missed doses
                const totalMissed = recent_missed_doses.length + missed_doses.length;
                expect(totalMissed).toBeGreaterThanOrEqual(4); // At least 4 doses over 14 days

                // Verify all missed doses are on the correct days (Monday, Tuesday, or Thursday)
                if (totalMissed > 0) {
                    const allMissedDates = [...recent_missed_doses, ...missed_doses];
                    allMissedDates.forEach((dateStr: string) => {
                        const [day, month, year] = dateStr.split('-').map(Number);
                        const dateObj = new Date(Date.UTC(year, month - 1, day));
                        const dayOfWeek = dateObj.getUTCDay(); // 0=Sunday, 1=Monday, 2=Tuesday, 4=Thursday

                        // Should only be Monday (1), Tuesday (2), or Thursday (4)
                        expect([1, 2, 4]).toContain(dayOfWeek);
                    });
                }
            } finally {
                await PatientProfile.findByIdAndUpdate(patientProfile._id, {
                    'medical_config.therapy_start_date': originalTherapyStart,
                    'medical_config.taken_doses': originalTakenDoses,
                    weekly_dosage: originalWeeklyDosage,
                });
            }
        });

        test('should separate recent missed doses (last 7 days) from older ones', async () => {
            const response = await api.get('/api/patient/missed-doses', {
                headers: { Authorization: `Bearer ${patientToken}` }
            });

            expect(response.status).toBe(200);
            const { recent_missed_doses, missed_doses } = response.data.data;

            recent_missed_doses.forEach((date: string) => {
                const [day, month, year] = date.split('-').map(Number);
                const dateObj = new Date(Date.UTC(year, month - 1, day));
                const now = new Date();
                const today = new Date(Date.UTC(now.getUTCFullYear(), now.getUTCMonth(), now.getUTCDate()));
                const sevenDaysAgo = new Date(today);
                sevenDaysAgo.setUTCDate(today.getUTCDate() - 7);

                expect(dateObj.getTime()).toBeLessThanOrEqual(today.getTime());
                expect(dateObj.getTime()).toBeGreaterThanOrEqual(sevenDaysAgo.getTime());
            });
        });

        test('should fail without therapy start date', async () => {
            const patientWithoutTherapy = await PatientProfile.create({
                assigned_doctor_id: doctorUser._id,
                hospital_id: primaryHospital._id,
                demographics: {
                    name: 'Patient Without Therapy',
                    age: 50,
                    gender: 'Female',
                    phone: '8888888888',
                    phone_verification: {
                        status: 'VERIFIED',
                        verified_at: new Date()
                    }
                },
                medical_config: {
                    target_inr: { min: 2.0, max: 3.0 }
                }
            });

            const userWithoutTherapy = await User.create({
                login_id: 'notherapy001',
                password: 'pass123',
                user_type: 'PATIENT',
                profile_id: patientWithoutTherapy._id,
                is_active: true
            });

            const loginResponse = await api.post('/api/auth/login', {
                login_id: 'notherapy001',
                password: 'pass123'
            });
            const token = loginResponse.data.data.token;

            const response = await api.get('/api/patient/missed-doses', {
                headers: { Authorization: `Bearer ${token}` }
            });

            expect(response.status).toBe(400);
            expect(response.data.success).toBe(false);
            expect(response.data.message).toBe('Therapy start date or dosage schedule is missing');
        });

        test('should fail without dosage schedule', async () => {
            const patientNoDosage = await PatientProfile.create({
                assigned_doctor_id: doctorUser._id,
                hospital_id: primaryHospital._id,
                demographics: {
                    name: 'Patient No Dosage',
                    age: 55,
                    gender: 'Male',
                    phone: '7777777777',
                    phone_verification: {
                        status: 'VERIFIED',
                        verified_at: new Date()
                    }
                },
                medical_config: {
                    therapy_start_date: new Date('2024-01-01'),
                    target_inr: { min: 2.0, max: 3.0 }
                }
            });

            const userNoDosage = await User.create({
                login_id: 'nodosage001',
                password: 'pass123',
                user_type: 'PATIENT',
                profile_id: patientNoDosage._id,
                is_active: true
            });

            const loginResponse = await api.post('/api/auth/login', {
                login_id: 'nodosage001',
                password: 'pass123'
            });
            const token = loginResponse.data.data.token;

            const response = await api.get('/api/patient/missed-doses', {
                headers: { Authorization: `Bearer ${token}` }
            });

            expect(response.status).toBe(400);
            expect(response.data.success).toBe(false);
        });

        test('should fail without authentication', async () => {
            const response = await api.get('/api/patient/missed-doses');

            expect(response.status).toBe(401);
            expect(response.data.success).toBe(false);
        });
    });

    describe('POST /api/patient/health-logs', () => {
        test('tenantless patients cannot use an existing session for clinical mutation', async () => {
            await PatientProfile.updateOne({ _id: patientProfile._id }, { $unset: { hospital_id: 1 } });
            try {
                const response = await api.post('/api/patient/health-logs', {
                    type: 'SIDE_EFFECT', description: 'Must be denied without tenant',
                }, { headers: { Authorization: `Bearer ${patientToken}` } });
                expect(response.status).toBe(403);
            } finally {
                await PatientProfile.updateOne({ _id: patientProfile._id }, {
                    $set: { hospital_id: primaryHospital._id },
                });
            }
        });
        test('should add health log successfully', async () => {
            const response = await api.post('/api/patient/health-logs', {
                type: 'SIDE_EFFECT',
                description: 'Mild headache after medication'
            }, {
                headers: { Authorization: `Bearer ${patientToken}` }
            });

            expect(response.status).toBe(200);
            expect(response.data.success).toBe(true);
        });

        test('should append longitudinal health logs of the same type and preserve prior doctor feedback', async () => {
            await PatientProfile.updateOne(
                { _id: patientProfile._id },
                {
                    $set: {
                        health_logs: [{
                            _id: new mongoose.Types.ObjectId(),
                            type: 'ILLNESS',
                            description: 'Experiencing mild cold symptoms',
                            date: new Date('2026-02-01T10:00:00.000Z'),
                            feedback: 'Monitor temperature and stay hydrated',
                        }],
                    },
                },
            );

            const response = await api.post('/api/patient/health-logs', {
                type: 'ILLNESS',
                description: 'Cold symptoms have improved'
            }, {
                headers: { Authorization: `Bearer ${patientToken}` }
            });

            expect(response.status).toBe(200);
            expect(response.data.success).toBe(true);

            const updated = await PatientProfile.findById(patientProfile._id).lean();
            const illnessLogs = (updated?.health_logs ?? []).filter((entry: any) => entry.type === 'ILLNESS');
            expect(illnessLogs).toHaveLength(2);
            expect(illnessLogs[0].description).toBe('Experiencing mild cold symptoms');
            expect(illnessLogs[0].feedback).toBe('Monitor temperature and stay hydrated');
            expect(illnessLogs[1].description).toBe('Cold symptoms have improved');
            expect(illnessLogs[1]._id).toBeDefined();
        });

        test('should safely append a health log when health_logs is null in storage', async () => {
            await PatientProfile.collection.updateOne(
                { _id: patientProfile._id },
                { $set: { health_logs: null } },
            );

            const response = await api.post('/api/patient/health-logs', {
                type: 'SIDE_EFFECT',
                description: 'Recovered from null health_logs',
            }, {
                headers: { Authorization: `Bearer ${patientToken}` },
            });

            expect(response.status).toBe(200);
            const updated = await PatientProfile.findById(patientProfile._id).lean();
            expect(Array.isArray(updated?.health_logs)).toBe(true);
            expect(updated?.health_logs).toHaveLength(1);
            expect(updated?.health_logs?.[0]?.description).toBe('Recovered from null health_logs');
            expect(updated?.health_logs?.[0]?._id).toBeDefined();
        });

        test('should fail with invalid health log type', async () => {
            const response = await api.post('/api/patient/health-logs', {
                type: 'INVALID_TYPE',
                description: 'Test description'
            }, {
                headers: { Authorization: `Bearer ${patientToken}` }
            });

            expect(response.status).toBe(400);
            expect(response.data.success).toBe(false);
        });

        test('should fail with missing type', async () => {
            const response = await api.post('/api/patient/health-logs', {
                description: 'Test description'
            }, {
                headers: { Authorization: `Bearer ${patientToken}` }
            });

            expect(response.status).toBe(400);
            expect(response.data.success).toBe(false);
        });

        test('should fail with missing description', async () => {
            const response = await api.post('/api/patient/health-logs', {
                type: 'FEVER'
            }, {
                headers: { Authorization: `Bearer ${patientToken}` }
            });

            expect(response.status).toBe(400);
            expect(response.data.success).toBe(false);
        });

        test('reports a concurrent assignment quarantine as conflict, not missing profile', async () => {
            const original = PatientProfile.findOneAndUpdate.bind(PatientProfile);
            const spy = jest.spyOn(PatientProfile, 'findOneAndUpdate').mockImplementationOnce((async (...args: any[]) => {
                await PatientProfile.updateOne({ _id: patientProfile._id }, {
                    $set: {
                        account_status: 'AssignmentConflict',
                        assignment_conflict: { detected_at: new Date(), reason: 'concurrent test quarantine' },
                    },
                });
                return original(...args) as any;
            }) as any);
            try {
                const response = await api.post('/api/patient/health-logs', {
                    type: 'SIDE_EFFECT', description: 'Must not be retained',
                }, { headers: { Authorization: `Bearer ${patientToken}` } });
                expect(response.status).toBe(409);
                expect(response.data.message).toMatch(/assignment is under review/i);
            } finally {
                spy.mockRestore();
                await PatientProfile.updateOne({ _id: patientProfile._id }, {
                    $set: { account_status: 'Active' }, $unset: { assignment_conflict: 1 },
                });
            }
        });

        test('should reject a whitespace-only health description', async () => {
            const response = await api.post('/api/patient/health-logs', {
                type: 'FEVER', description: '   '
            }, { headers: { Authorization: `Bearer ${patientToken}` } });

            expect(response.status).toBe(400);
        });

        test('should fail without authentication', async () => {
            const response = await api.post('/api/patient/health-logs', {
                type: 'LIFESTYLE',
                description: 'Test'
            });

            expect(response.status).toBe(401);
            expect(response.data.success).toBe(false);
        });
    });

    describe('PUT /api/patient/profile', () => {
        test('should update patient name', async () => {
            const response = await api.put('/api/patient/profile', {
                demographics: {
                    name: 'Updated Patient Name'
                }
            }, {
                headers: { Authorization: `Bearer ${patientToken}` }
            });

            expect(response.status).toBe(200);
            expect(response.data.success).toBe(true);
            expect(response.data.data.profile.demographics.name).toBe('Updated Patient Name');
        });

        test('should update patient age', async () => {
            const response = await api.put('/api/patient/profile', {
                demographics: {
                    age: 50
                }
            }, {
                headers: { Authorization: `Bearer ${patientToken}` }
            });

            expect(response.status).toBe(200);
            expect(response.data.success).toBe(true);
            expect(response.data.data.profile.demographics.age).toBe(50);
        });

        test('should update patient gender', async () => {
            const response = await api.put('/api/patient/profile', {
                demographics: {
                    gender: 'Female'
                }
            }, {
                headers: { Authorization: `Bearer ${patientToken}` }
            });

            expect(response.status).toBe(200);
            expect(response.data.success).toBe(true);
            expect(response.data.data.profile.demographics.gender).toBe('Female');
        });

        test('should update patient phone', async () => {
            await PatientProfile.findByIdAndUpdate(patientProfile._id, {
                'demographics.phone_verification': {
                    status: 'VERIFIED',
                    verified_at: new Date()
                }
            });

            const response = await api.put('/api/patient/profile', {
                demographics: {
                    phone: '5555555555'
                }
            }, {
                headers: { Authorization: `Bearer ${patientToken}` }
            });

            expect(response.status).toBe(200);
            expect(response.data.success).toBe(true);
            expect(response.data.data.profile.demographics.phone).toBe('+915555555555');
            expect(response.data.data.profile.demographics.phone_verification.status).toBe('PENDING');
            expect(response.data.data.profile.demographics.phone_verification.verified_at).toBeUndefined();

            await PatientProfile.findByIdAndUpdate(patientProfile._id, {
                $set: {
                    'demographics.phone_verification': {
                        status: 'VERIFIED',
                        verified_at: new Date()
                    }
                }
            });
        });

        test('should fail when updating patient phone to a non-numeric value', async () => {
            const response = await api.put('/api/patient/profile', {
                demographics: {
                    phone: '55555abcde'
                }
            }, {
                headers: { Authorization: `Bearer ${patientToken}` }
            });

            expect(response.status).toBe(400);
            expect(response.data.success).toBe(false);
        });

        test('should update next of kin information', async () => {
            const response = await api.put('/api/patient/profile', {
                demographics: {
                    next_of_kin: {
                        name: 'Updated Kin',
                        relation: 'Child',
                        phone: '4444444444'
                    }
                }
            }, {
                headers: { Authorization: `Bearer ${patientToken}` }
            });

            expect(response.status).toBe(200);
            expect(response.data.success).toBe(true);
            expect(response.data.data.profile.demographics.next_of_kin.name).toBe('Updated Kin');
            expect(response.data.data.profile.demographics.next_of_kin.relation).toBe('Child');
        });

        test('should update multiple demographics fields', async () => {
            const response = await api.put('/api/patient/profile', {
                demographics: {
                    name: 'Multi Update Patient',
                    age: 60,
                    phone: '3333333333'
                }
            }, {
                headers: { Authorization: `Bearer ${patientToken}` }
            });

            expect(response.status).toBe(200);
            expect(response.data.success).toBe(true);
            expect(response.data.data.profile.demographics.name).toBe('Multi Update Patient');
            expect(response.data.data.profile.demographics.age).toBe(60);
            expect(response.data.data.profile.demographics.phone).toBe('+913333333333');

            await PatientProfile.findByIdAndUpdate(patientProfile._id, {
                $set: {
                    'demographics.phone_verification': {
                        status: 'VERIFIED',
                        verified_at: new Date()
                    }
                }
            });
        });

        test('should update medical history', async () => {
            const response = await api.put('/api/patient/profile', {
                medical_history: [
                    {
                        diagnosis: 'Hypertension',
                        duration_value: 5,
                        duration_unit: 'Years'
                    },
                    {
                        diagnosis: 'Type 2 Diabetes',
                        duration_value: 3,
                        duration_unit: 'Years'
                    }
                ]
            }, {
                headers: { Authorization: `Bearer ${patientToken}` }
            });

            expect(response.status).toBe(200);
            expect(response.data.success).toBe(true);
            expect(response.data.data.profile.medical_history.length).toBe(2);
            expect(response.data.data.profile.medical_history[0].diagnosis).toBe('Hypertension');
        });

        test('should update multiple profile fields', async () => {
            const response = await api.put('/api/patient/profile', {
                demographics: {
                    name: 'Complete Update',
                    age: 65,
                    gender: 'Male'
                },
                medical_history: [{
                    diagnosis: 'Updated Condition',
                    duration_value: 1,
                    duration_unit: 'Years'
                }]
            }, {
                headers: { Authorization: `Bearer ${patientToken}` }
            });

            expect(response.status).toBe(200);
            expect(response.data.success).toBe(true);
            expect(response.data.data.profile.demographics.name).toBe('Complete Update');
        });

        test('should fail with invalid gender', async () => {
            const response = await api.put('/api/patient/profile', {
                demographics: {
                    gender: 'InvalidGender'
                }
            }, {
                headers: { Authorization: `Bearer ${patientToken}` }
            });

            expect(response.status).toBe(400);
            expect(response.data.success).toBe(false);
        });

        test('should fail with negative age', async () => {
            const response = await api.put('/api/patient/profile', {
                demographics: {
                    age: -5
                }
            }, {
                headers: { Authorization: `Bearer ${patientToken}` }
            });

            expect(response.status).toBe(400);
            expect(response.data.success).toBe(false);
        });

        test('should fail with zero age', async () => {
            const response = await api.put('/api/patient/profile', {
                demographics: {
                    age: 0
                }
            }, {
                headers: { Authorization: `Bearer ${patientToken}` }
            });

            expect(response.status).toBe(400);
            expect(response.data.success).toBe(false);
        });

        test('should fail with empty name', async () => {
            const response = await api.put('/api/patient/profile', {
                demographics: {
                    name: ''
                }
            }, {
                headers: { Authorization: `Bearer ${patientToken}` }
            });

            expect(response.status).toBe(400);
            expect(response.data.success).toBe(false);
        });

        test('should fail when trying to update therapy_drug (doctor only)', async () => {
            const response = await api.put('/api/patient/profile', {
                medical_config: {
                    therapy_drug: 'Apixaban'
                }
            }, {
                headers: { Authorization: `Bearer ${patientToken}` }
            });

            expect(response.status).toBe(400);
            expect(response.data.success).toBe(false);
        });

        test('should reject patient changes to clinician-maintained therapy start', async () => {
            const before = await PatientProfile.findById(patientProfile._id).lean();
            const response = await api.put('/api/patient/profile', {
                medical_config: {
                    therapy_start_date: new Date('2026-01-01T00:00:00.000Z')
                }
            }, {
                headers: { Authorization: `Bearer ${patientToken}` }
            });

            expect(response.status).toBe(400);
            expect(response.data.success).toBe(false);
            expect(response.data.message).toBe('Validation failed');
            const after = await PatientProfile.findById(patientProfile._id).lean();
            expect(after?.medical_config?.therapy_start_date?.toISOString())
                .toBe(before?.medical_config?.therapy_start_date?.toISOString());
        });

        test('should fail when trying to update weekly_dosage (doctor only)', async () => {
            const response = await api.put('/api/patient/profile', {
                weekly_dosage: {
                    monday: 10,
                    tuesday: 10
                }
            }, {
                headers: { Authorization: `Bearer ${patientToken}` }
            });

            expect(response.status).toBe(400);
            expect(response.data.success).toBe(false);
        });

        test('should fail with invalid duration unit', async () => {
            const response = await api.put('/api/patient/profile', {
                medical_history: [
                    {
                        diagnosis: 'Test',
                        duration_value: 5,
                        duration_unit: 'InvalidUnit'
                    }
                ]
            }, {
                headers: { Authorization: `Bearer ${patientToken}` }
            });

            expect(response.status).toBe(400);
            expect(response.data.success).toBe(false);
        });

        test('should fail without authentication', async () => {
            const response = await api.put('/api/patient/profile', {
                demographics: {
                    name: 'Test'
                }
            });

            expect(response.status).toBe(401);
            expect(response.data.success).toBe(false);
        });

        test('should not reset phone_verification when legacy 10-digit stored phone matches incoming phone', async () => {
            const verifiedAt = new Date('2026-01-15T12:00:00.000Z');
            await PatientProfile.updateOne(
                { _id: patientProfile._id },
                {
                    $set: {
                        'demographics.phone': '9876543210',
                        'demographics.phone_verification': {
                            status: 'VERIFIED',
                            verified_at: verifiedAt,
                        },
                    },
                },
            );

            const response = await api.put('/api/patient/profile', {
                demographics: {
                    phone: '9876543210',
                },
            }, {
                headers: { Authorization: `Bearer ${patientToken}` },
            });

            expect(response.status).toBe(200);
            expect(response.data.data.profile.demographics.phone).toBe('+919876543210');
            expect(response.data.data.profile.demographics.phone_verification.status).toBe('VERIFIED');
            expect(new Date(response.data.data.profile.demographics.phone_verification.verified_at).toISOString())
                .toBe(verifiedAt.toISOString());
        });

        test('should return 409 Conflict when updating profile of a Discharged patient even without medical_history', async () => {
            await PatientProfile.updateOne(
                { _id: patientProfile._id },
                { $set: { account_status: 'Discharged' } },
            );
            try {
                const response = await api.put('/api/patient/profile', {
                    demographics: { name: 'Discharged Rename Attempt' },
                }, {
                    headers: { Authorization: `Bearer ${patientToken}` },
                });
                expect(response.status).toBe(409);
            } finally {
                await PatientProfile.updateOne(
                    { _id: patientProfile._id },
                    { $set: { account_status: 'Active' } },
                );
            }
        });

        test('should allow explicitly clearing optional demographics fields and reject unknown fields', async () => {
            const invalidExtra = await api.put('/api/patient/profile', {
                demographics: { name: 'Valid Name', unknown_field: true },
            }, {
                headers: { Authorization: `Bearer ${patientToken}` },
            });
            expect(invalidExtra.status).toBe(400);

            const invalidAge = await api.put('/api/patient/profile', {
                demographics: { age: 150 },
            }, {
                headers: { Authorization: `Bearer ${patientToken}` },
            });
            expect(invalidAge.status).toBe(400);

            const cleared = await api.put('/api/patient/profile', {
                demographics: {
                    age: null,
                    next_of_kin: null,
                },
            }, {
                headers: { Authorization: `Bearer ${patientToken}` },
            });
            expect(cleared.status).toBe(200);
            expect(cleared.data.data.profile.demographics.age).toBeUndefined();
            expect(cleared.data.data.profile.demographics.next_of_kin).toBeUndefined();

            // Restore age for subsequent tests
            await api.put('/api/patient/profile', {
                demographics: { age: 45 },
            }, { headers: { Authorization: `Bearer ${patientToken}` } });
        });
    });

    describe('Doctor update notifications', () => {
        beforeEach(async () => {
            await Notification.deleteMany({
                user_id: patientUser._id,
                type: NotificationType.DOCTOR_UPDATE,
            });
        });

        test('should include unread count and latest doctor update in profile response', async () => {
            await Notification.create({
                user_id: patientUser._id,
                type: NotificationType.DOCTOR_UPDATE,
                title: 'Older update',
                message: 'Older message',
                is_read: false,
                createdAt: new Date('2026-01-10T10:00:00.000Z'),
                updatedAt: new Date('2026-01-10T10:00:00.000Z'),
                data: {
                    change_type: 'INSTRUCTIONS_UPDATED',
                    changed_fields: ['medical_config.instructions'],
                }
            });
            await Notification.create({
                user_id: patientUser._id,
                type: NotificationType.DOCTOR_UPDATE,
                title: 'Latest update',
                message: 'Latest message',
                is_read: true,
                createdAt: new Date('2026-01-11T10:00:00.000Z'),
                updatedAt: new Date('2026-01-11T10:00:00.000Z'),
                data: {
                    change_type: 'INSTRUCTIONS_UPDATED',
                    changed_fields: ['medical_config.instructions'],
                }
            });

            const response = await api.get('/api/patient/profile', {
                headers: { Authorization: `Bearer ${patientToken}` }
            });

            expect(response.status).toBe(200);
            expect(response.data.data.doctor_updates.unread_count).toBe(1);
            expect(response.data.data.doctor_updates.latest.title).toBe('Latest update');
        });

        test('should return only unread doctor updates when unread_only=true', async () => {
            await Notification.create({
                user_id: patientUser._id,
                type: NotificationType.DOCTOR_UPDATE,
                title: 'Unread update',
                message: 'Unread message',
                is_read: false,
                data: {
                    change_type: 'INSTRUCTIONS_UPDATED',
                    changed_fields: ['medical_config.instructions'],
                }
            });
            await Notification.create({
                user_id: patientUser._id,
                type: NotificationType.DOCTOR_UPDATE,
                title: 'Read update',
                message: 'Read message',
                is_read: true,
                data: {
                    change_type: 'INSTRUCTIONS_UPDATED',
                    changed_fields: ['medical_config.instructions'],
                }
            });

            const response = await api.get('/api/patient/doctor-updates?unread_only=true&limit=20', {
                headers: { Authorization: `Bearer ${patientToken}` }
            });

            expect(response.status).toBe(200);
            expect(response.data.success).toBe(true);
            expect(response.data.data.updates.length).toBe(1);
            expect(response.data.data.updates[0].title).toBe('Unread update');
            expect(response.data.data.updates[0].is_read).toBe(false);
        });

        test('should return doctor updates summary', async () => {
            await Notification.create({
                user_id: patientUser._id,
                type: NotificationType.DOCTOR_UPDATE,
                title: 'Summary older',
                message: 'Older summary message',
                is_read: false,
                createdAt: new Date('2026-02-01T10:00:00.000Z'),
                updatedAt: new Date('2026-02-01T10:00:00.000Z'),
                data: {
                    change_type: 'INSTRUCTIONS_UPDATED',
                    changed_fields: ['medical_config.instructions'],
                }
            });
            await Notification.create({
                user_id: patientUser._id,
                type: NotificationType.DOCTOR_UPDATE,
                title: 'Summary latest',
                message: 'Latest summary message',
                is_read: true,
                createdAt: new Date('2026-02-02T10:00:00.000Z'),
                updatedAt: new Date('2026-02-02T10:00:00.000Z'),
                data: {
                    change_type: 'INSTRUCTIONS_UPDATED',
                    changed_fields: ['medical_config.instructions'],
                }
            });

            const response = await api.get('/api/patient/doctor-updates/summary', {
                headers: { Authorization: `Bearer ${patientToken}` }
            });

            expect(response.status).toBe(200);
            expect(response.data.success).toBe(true);
            expect(response.data.data.unread_count).toBe(1);
            expect(response.data.data.latest.title).toBe('Summary latest');
        });

        test('should mark all doctor updates as read', async () => {
            await Notification.create({
                user_id: patientUser._id,
                type: NotificationType.DOCTOR_UPDATE,
                title: 'Unread update 1',
                message: 'Unread message 1',
                is_read: false,
                data: {
                    change_type: 'INSTRUCTIONS_UPDATED',
                    changed_fields: ['medical_config.instructions'],
                }
            });
            await Notification.create({
                user_id: patientUser._id,
                type: NotificationType.DOCTOR_UPDATE,
                title: 'Unread update 2',
                message: 'Unread message 2',
                is_read: false,
                data: {
                    change_type: 'INSTRUCTIONS_UPDATED',
                    changed_fields: ['medical_config.instructions'],
                }
            });

            const markResponse = await api.patch('/api/patient/doctor-updates/read-all', {}, {
                headers: { Authorization: `Bearer ${patientToken}` }
            });

            expect(markResponse.status).toBe(200);
            expect(markResponse.data.success).toBe(true);
            expect(markResponse.data.data.marked_count).toBe(2);

            const profileResponse = await api.get('/api/patient/profile', {
                headers: { Authorization: `Bearer ${patientToken}` }
            });

            expect(profileResponse.status).toBe(200);
            expect(profileResponse.data.data.doctor_updates.unread_count).toBe(0);
        });

        test('should include persisted notification-based doctor updates', async () => {
            await Notification.create({
                user_id: patientUser._id,
                type: NotificationType.DOCTOR_UPDATE,
                title: 'Doctor updated instructions',
                message: 'Please follow the revised care plan.',
                is_read: false,
                data: {
                    change_type: 'INSTRUCTIONS_UPDATED',
                    changed_fields: ['medical_config.instructions'],
                }
            });

            const response = await api.get('/api/patient/doctor-updates?limit=20', {
                headers: { Authorization: `Bearer ${patientToken}` }
            });

            expect(response.status).toBe(200);
            expect(response.data.success).toBe(true);
            expect(response.data.data.updates.length).toBeGreaterThan(0);
            const item = response.data.data.updates.find(
                (u: any) => u.title === 'Doctor updated instructions'
            );
            expect(item).toBeDefined();
            expect(item.is_read).toBe(false);
            expect(item.change_type).toBe('INSTRUCTIONS_UPDATED');
        });

        test('should mark a single doctor update as read idempotently without overwriting read_at', async () => {
            const created = await Notification.create({
                user_id: patientUser._id,
                type: NotificationType.DOCTOR_UPDATE,
                title: 'Single update',
                message: 'Check dosage',
                is_read: false,
                data: { change_type: 'DOSAGE_UPDATED', changed_fields: ['weekly_dosage'] },
            });

            const first = await api.patch(`/api/patient/doctor-updates/${created._id}/read`, {}, {
                headers: { Authorization: `Bearer ${patientToken}` },
            });
            expect(first.status).toBe(200);
            const afterFirst = await Notification.findById(created._id).lean();
            expect(afterFirst?.is_read).toBe(true);
            expect(afterFirst?.read_at).toBeDefined();

            await new Promise((r) => setTimeout(r, 25));
            const second = await api.patch(`/api/patient/doctor-updates/${created._id}/read`, {}, {
                headers: { Authorization: `Bearer ${patientToken}` },
            });
            expect(second.status).toBe(200);
            const afterSecond = await Notification.findById(created._id).lean();
            expect(afterSecond?.read_at?.getTime()).toBe(afterFirst?.read_at?.getTime());
        });

        test('should reject cross-patient IDOR on doctor-updates mark-as-read with 404', async () => {
            const otherUserId = new mongoose.Types.ObjectId();
            const foreignUpdate = await Notification.create({
                user_id: otherUserId,
                type: NotificationType.DOCTOR_UPDATE,
                title: 'Other patient update',
                message: 'Private clinical update',
                is_read: false,
            });

            const response = await api.patch(`/api/patient/doctor-updates/${foreignUpdate._id}/read`, {}, {
                headers: { Authorization: `Bearer ${patientToken}` },
            });
            expect(response.status).toBe(404);
            const persisted = await Notification.findById(foreignUpdate._id).lean();
            expect(persisted?.is_read).toBe(false);
            await Notification.deleteOne({ _id: foreignUpdate._id });
        });
    });

    describe('General notifications', () => {
        beforeEach(async () => {
            await Notification.deleteMany({ user_id: patientUser._id });
        });

        test('should list notifications with unread count', async () => {
            await Notification.create({
                user_id: patientUser._id,
                type: NotificationType.SYSTEM_ANNOUNCEMENT,
                title: 'System alert',
                message: 'Please review the latest guidance.',
                is_read: false,
            });

            const response = await api.get('/api/patient/notifications?page=1&limit=20', {
                headers: { Authorization: `Bearer ${patientToken}` }
            });

            expect(response.status).toBe(200);
            expect(response.data.success).toBe(true);
            expect(response.data.data.unread_count).toBe(1);
            expect(Array.isArray(response.data.data.notifications)).toBe(true);
        });

        test('should mark a notification as read', async () => {
            const created = await Notification.create({
                user_id: patientUser._id,
                type: NotificationType.SYSTEM_ANNOUNCEMENT,
                title: 'Read me',
                message: 'Mark this as read',
                is_read: false,
            });

            const response = await api.patch(`/api/patient/notifications/${created._id}/read`, {}, {
                headers: { Authorization: `Bearer ${patientToken}` }
            });

            expect(response.status).toBe(200);
            expect(response.data.success).toBe(true);

            const fresh = await Notification.findById(created._id);
            expect(fresh?.is_read).toBe(true);
        });

        test('should fetch unread notification count and mark all notifications as read', async () => {
            await Notification.create([
                {
                    user_id: patientUser._id,
                    type: NotificationType.SYSTEM_ANNOUNCEMENT,
                    title: 'Unread 1',
                    message: 'Message 1',
                    is_read: false,
                },
                {
                    user_id: patientUser._id,
                    type: NotificationType.SYSTEM_ANNOUNCEMENT,
                    title: 'Unread 2',
                    message: 'Message 2',
                    is_read: false,
                },
            ]);

            const countBefore = await api.get('/api/patient/notifications/unread-count', {
                headers: { Authorization: `Bearer ${patientToken}` },
            });
            expect(countBefore.status).toBe(200);
            expect(countBefore.data.data.unread_count).toBe(2);

            const markAll = await api.patch('/api/patient/notifications/read-all', {}, {
                headers: { Authorization: `Bearer ${patientToken}` },
            });
            expect(markAll.status).toBe(200);
            expect(markAll.data.data.marked_count).toBe(2);

            const countAfter = await api.get('/api/patient/notifications/unread-count', {
                headers: { Authorization: `Bearer ${patientToken}` },
            });
            expect(countAfter.status).toBe(200);
            expect(countAfter.data.data.unread_count).toBe(0);
        });

        test('should reject cross-patient notification IDOR with 404', async () => {
            const otherUserId = new mongoose.Types.ObjectId();
            const foreignNotification = await Notification.create({
                user_id: otherUserId,
                type: NotificationType.SYSTEM_ANNOUNCEMENT,
                title: 'Foreign notification',
                message: 'Should not be readable by another patient',
                is_read: false,
            });

            const response = await api.patch(`/api/patient/notifications/${foreignNotification._id}/read`, {}, {
                headers: { Authorization: `Bearer ${patientToken}` },
            });
            expect(response.status).toBe(404);
            const persisted = await Notification.findById(foreignNotification._id).lean();
            expect(persisted?.is_read).toBe(false);
            await Notification.deleteOne({ _id: foreignNotification._id });
        });

        const openAndCloseSseStream = async (url: string, headers?: Record<string, string>) => {
            const controller = new AbortController();
            const response = await api.get(url, {
                headers,
                responseType: 'stream',
                signal: controller.signal,
            });
            const status = response.status;
            const contentType = String(response.headers['content-type'] ?? '');
            if (response.data && typeof response.data.destroy === 'function') {
                response.data.destroy();
            }
            controller.abort();
            return { status, contentType };
        };

        test('should allow active bearer token on SSE stream and reject revoked or rotated bearer tokens', async () => {
            const loginResponse = await api.post('/api/auth/login', {
                login_id: 'patient001',
                password: 'patient123'
            });
            const token = loginResponse.data.data.token;

            const active = await openAndCloseSseStream('/api/patient/notifications/stream', {
                Authorization: `Bearer ${token}`,
            });
            expect(active.status).toBe(200);
            expect(active.contentType).toContain('text/event-stream');

            await api.post('/api/auth/logout', {}, {
                headers: { Authorization: `Bearer ${token}` }
            });

            const revoked = await api.get('/api/patient/notifications/stream', {
                headers: { Authorization: `Bearer ${token}` },
            });
            expect(revoked.status).toBe(401);
            expect(revoked.data.success).toBe(false);

            const loginForRotation = await api.post('/api/auth/login', {
                login_id: 'patient001',
                password: 'patient123'
            });
            const preRotateToken = loginForRotation.data.data.token;
            const refreshToken = loginForRotation.data.data.refresh_token;

            const refreshResponse = await api.post('/api/auth/refresh', {
                refresh_token: refreshToken,
            });
            expect(refreshResponse.status).toBe(200);

            const rotated = await api.get('/api/patient/notifications/stream', {
                headers: { Authorization: `Bearer ${preRotateToken}` },
            });
            expect(rotated.status).toBe(401);
            expect(rotated.data.success).toBe(false);
        });

        test('should issue single-use stream ticket and reject replayed, revoked, and rotated tickets', async () => {
            const loginResponse = await api.post('/api/auth/login', {
                login_id: 'patient001',
                password: 'patient123'
            });
            const token = loginResponse.data.data.token;

            const ticketRes = await api.post('/api/patient/notifications/stream-ticket', {}, {
                headers: { Authorization: `Bearer ${token}` },
            });
            expect(ticketRes.status).toBe(200);
            const ticket = ticketRes.data.data.ticket as string;
            expect(typeof ticket).toBe('string');

            // First use succeeds
            const active = await openAndCloseSseStream(`/api/patient/notifications/stream?ticket=${encodeURIComponent(ticket)}`);
            expect(active.status).toBe(200);
            expect(active.contentType).toContain('text/event-stream');

            // Replaying the same single-use ticket fails
            const replayed = await api.get(`/api/patient/notifications/stream?ticket=${encodeURIComponent(ticket)}`);
            expect(replayed.status).toBe(401);

            // Ticket minted before logout fails after logout
            const ticketBeforeLogoutRes = await api.post('/api/patient/notifications/stream-ticket', {}, {
                headers: { Authorization: `Bearer ${token}` },
            });
            const ticketBeforeLogout = ticketBeforeLogoutRes.data.data.ticket as string;
            await api.post('/api/auth/logout', {}, {
                headers: { Authorization: `Bearer ${token}` },
            });
            const revokedTicket = await api.get(`/api/patient/notifications/stream?ticket=${encodeURIComponent(ticketBeforeLogout)}`);
            expect(revokedTicket.status).toBe(401);

            // Ticket minted before refresh fails after rotation
            const login2 = await api.post('/api/auth/login', {
                login_id: 'patient001',
                password: 'patient123',
            });
            const ticketBeforeRefreshRes = await api.post('/api/patient/notifications/stream-ticket', {}, {
                headers: { Authorization: `Bearer ${login2.data.data.token}` },
            });
            const ticketBeforeRefresh = ticketBeforeRefreshRes.data.data.ticket as string;
            const refreshed = await api.post('/api/auth/refresh', {
                refresh_token: login2.data.data.refresh_token,
            });
            expect(refreshed.status).toBe(200);
            const rotatedTicket = await api.get(`/api/patient/notifications/stream?ticket=${encodeURIComponent(ticketBeforeRefresh)}`);
            expect(rotatedTicket.status).toBe(401);
        });
    });

    describe('GET /api/patient/dosage-calendar', () => {
        test('should get dosage calendar successfully with default parameters', async () => {
            const response = await api.get('/api/patient/dosage-calendar', {
                headers: { Authorization: `Bearer ${patientToken}` }
            });

            expect(response.status).toBe(200);
            expect(response.data.success).toBe(true);
            expect(response.data.message).toBe('Calendar data fetched');
            expect(response.data.data).toHaveProperty('calendar_data');
            expect(response.data.data).toHaveProperty('date_range');
            expect(response.data.data).toHaveProperty('therapy_start');
            expect(Array.isArray(response.data.data.calendar_data)).toBe(true);

            // Verify calendar data structure
            if (response.data.data.calendar_data.length > 0) {
                const firstEntry = response.data.data.calendar_data[0];
                expect(firstEntry).toHaveProperty('date');
                expect(firstEntry).toHaveProperty('status');
                expect(firstEntry).toHaveProperty('dosage');
                expect(firstEntry).toHaveProperty('day_of_week');
                expect(['taken', 'missed', 'scheduled']).toContain(firstEntry.status);
            }
        });

        test('should get dosage calendar with specific months parameter', async () => {
            const response = await api.get('/api/patient/dosage-calendar?months=2', {
                headers: { Authorization: `Bearer ${patientToken}` }
            });

            expect(response.status).toBe(200);
            expect(response.data.success).toBe(true);
            expect(Array.isArray(response.data.data.calendar_data)).toBe(true);
        });

        test('should limit months parameter to maximum of 6', async () => {
            const capped = await api.get('/api/patient/dosage-calendar?months=10', {
                headers: { Authorization: `Bearer ${patientToken}` }
            });
            const sixMonths = await api.get('/api/patient/dosage-calendar?months=6', {
                headers: { Authorization: `Bearer ${patientToken}` }
            });

            expect(capped.status).toBe(200);
            expect(capped.data.success).toBe(true);
            expect(Array.isArray(capped.data.data.calendar_data)).toBe(true);
            expect(sixMonths.status).toBe(200);
            // months=10 must not exceed the months=6 window
            expect(capped.data.data.calendar_data.length).toBe(sixMonths.data.data.calendar_data.length);
            expect(capped.data.data.date_range).toEqual(sixMonths.data.data.date_range);
        });

        test('should handle start_date parameter', async () => {
            const startDate = '01-02-2024'; // DD-MM-YYYY
            const response = await api.get(`/api/patient/dosage-calendar?start_date=${startDate}&months=1`, {
                headers: { Authorization: `Bearer ${patientToken}` }
            });

            expect(response.status).toBe(200);
            expect(response.data.success).toBe(true);
            expect(response.data.data.date_range.end).toBe(startDate);
        });

        test('should reject malformed dosage calendar query values', async () => {
            const invalidDate = await api.get('/api/patient/dosage-calendar?start_date=31-02-2026', {
                headers: { Authorization: `Bearer ${patientToken}` }
            });
            const invalidMonths = await api.get('/api/patient/dosage-calendar?months=abc', {
                headers: { Authorization: `Bearer ${patientToken}` }
            });

            expect(invalidDate.status).toBe(400);
            expect(invalidMonths.status).toBe(400);
        });

        test('should return only scheduled doses for the configured days', async () => {
            const response = await api.get('/api/patient/dosage-calendar?months=1', {
                headers: { Authorization: `Bearer ${patientToken}` }
            });

            expect(response.status).toBe(200);
            const calendarData = response.data.data.calendar_data;

            // Verify only days with dosage > 0 are included
            calendarData.forEach((entry: any) => {
                expect(['monday', 'tuesday', 'wednesday', 'thursday', 'friday']).toContain(entry.day_of_week);
                expect(entry.dosage).toBeGreaterThan(0);
            });
        });

        test('should mark taken doses correctly in calendar', async () => {
            // Use a scheduled weekday within the calendar window (patient mon–fri dosages).
            const doseDate = '10-02-2026'; // Tuesday
            const take = await api.post('/api/patient/dosage', {
                date: doseDate,
            }, {
                headers: { Authorization: `Bearer ${patientToken}` }
            });
            expect(take.status).toBe(200);

            // Then fetch calendar covering that date
            const response = await api.get('/api/patient/dosage-calendar?start_date=28-02-2026&months=1', {
                headers: { Authorization: `Bearer ${patientToken}` }
            });

            expect(response.status).toBe(200);
            const takenEntry = response.data.data.calendar_data.find((entry: any) => entry.date === doseDate);
            expect(takenEntry).toBeDefined();
            expect(takenEntry.status).toBe('taken');
        });

        test('should fail without authentication', async () => {
            const response = await api.get('/api/patient/dosage-calendar');

            expect(response.status).toBe(401);
            expect(response.data.success).toBe(false);
        });

        test('should return 400 if therapy_start_date is missing', async () => {
            // Create a patient without therapy_start_date
            const incompleteProfile = await PatientProfile.create({
                assigned_doctor_id: doctorUser._id,
                hospital_id: primaryHospital._id,
                demographics: {
                    name: 'Incomplete Patient',
                    age: 40,
                    gender: 'Female',
                    phone: '1111111111',
                    phone_verification: {
                        status: 'VERIFIED',
                        verified_at: new Date()
                    }
                },
                weekly_dosage: {
                    monday: 5,
                    tuesday: 5,
                    wednesday: 5,
                    thursday: 5,
                    friday: 5,
                    saturday: 0,
                    sunday: 0
                }
            });

            const incompleteUser = await User.create({
                login_id: 'incomplete001',
                password: 'test123',
                user_type: 'PATIENT',
                profile_id: incompleteProfile._id,
                is_active: true
            });

            const loginResponse = await api.post('/api/auth/login', {
                login_id: 'incomplete001',
                password: 'test123'
            });
            const incompleteToken = loginResponse.data.data.token;

            const response = await api.get('/api/patient/dosage-calendar', {
                headers: { Authorization: `Bearer ${incompleteToken}` }
            });

            expect(response.status).toBe(400);
            expect(response.data.success).toBe(false);
            expect(response.data.message).toBe('Therapy start date or dosage schedule is missing');
        });

        test('should not return dates before therapy start date', async () => {
            const response = await api.get('/api/patient/dosage-calendar?months=50', {
                headers: { Authorization: `Bearer ${patientToken}` }
            });

            expect(response.status).toBe(200);
            const calendarData = response.data.data.calendar_data;
            const therapyStart = new Date('2024-01-01');

            calendarData.forEach((entry: any) => {
                const [day, month, year] = entry.date.split('-').map(Number);
                const entryDate = new Date(Date.UTC(year, month - 1, day));
                expect(entryDate.getTime()).toBeGreaterThanOrEqual(therapyStart.getTime());
            });
        });

        test('should clamp end-of-month rollover when subtracting months in dosage calendar', async () => {
            const response = await api.get('/api/patient/dosage-calendar?start_date=31-03-2026&months=1', {
                headers: { Authorization: `Bearer ${patientToken}` },
            });

            expect(response.status).toBe(200);
            expect(response.data.data.date_range).toEqual({
                start: '28-02-2026',
                end: '31-03-2026',
            });
        });
    });
})
