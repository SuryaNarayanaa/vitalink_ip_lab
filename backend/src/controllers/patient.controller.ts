import { formatLocalizedTemplate } from '@alias/services/presentation-copy.service'
import { Request, Response } from 'express'
import mongoose from 'mongoose'
import { ApiError, ApiResponse, asyncHandler } from '@alias/utils'
import { StatusCodes } from 'http-status-codes'
import { DoctorProfile, FileAsset, Notification, PatientProfile, User } from '@alias/models'
import { NotificationPriority, NotificationType } from '@alias/models/notification.model'
import { UserType } from '@alias/validators'
import { normalizeIndianPrimaryPhoneNumber } from '@alias/validators/phone.validator'
import { isFeatureEnabled } from '@alias/services/config.service'
import * as notificationService from '@alias/services/notification.service'
import { registerUserNotificationStream } from '@alias/services/realtime-notification.service'
import { publishClinicalNotificationToUser } from '@alias/services/realtime-notification.service'
import { cancelNotificationPush, enqueueNotificationPush } from '@alias/services/notification-delivery.service'
import { getObjectIdString } from '@alias/utils/objectid'
import { hasActiveClinicalHospitalAccess } from '@alias/services/hospital-access.service'
import type {
	DoctorUpdatesQueryInput,
	MarkNotificationReadInput,
	MarkDoctorUpdateReadInput,
	NotificationsQueryInput,
	ReportsQueryInput,
	ReportInput,
	TakeDosageInput,
	UpdateHealthLog,
	UpdateProfileInput
} from '@alias/validators/patient.validator'
import logger, { sanitizeLogText } from '@alias/utils/logger'
import { FileValidationError, isLegacyFileReferenceEligible } from '@alias/utils/fileUpload'
import { MalwareScanError } from '@alias/services/malware-scan.service'
import { FileAssetPurpose, FileAssetStatus } from '@alias/models/fileasset.model'
import { compensateFileAsset, resolveAssetDownloadUrl, resolveAssetDownloadUrls, retireReplacedFileAsset, uploadTrackedFile } from '@alias/services/fileasset.service'
import { config } from '@alias/config'
import { buildDoseHistory, doseRecordForDay } from '@alias/services/doctor-attention.service'
import {
	calendarDateKeyInTimeZone,
	formatDDMMYYYY,
	nextUtcDay,
	parseStrictDateOnly,
	subtractUtcMonthsClamped,
	toUtcMidnight,
	utcDateFromKey,
	utcDateOnlyKey,
} from '@alias/utils/dateOnly'
import { getSafeInrTargetRange } from '@alias/utils/inrThresholds'
import { acquirePatientFileOperationLease } from '@alias/services/patient-file-purge.service'
import { createNotificationStreamTicket } from '@alias/services/notification-stream-ticket.service'
import { resolveStreamUserOrThrow } from '@alias/services/notification-stream-auth.service'
import type { AuthUserSnapshot } from '@alias/types/auth-user'

type DoctorUpdateEvent = {
	data?: {
		template_key?: string
		doctor?: string
		date?: string
		report_id?: string
		review_outcome?: string
	}
	_id: string
	title: string
	message: string
	change_type: string
	changed_fields: string[]
	is_read: boolean
	created_at: Date
	changed_by_doctor_id?: unknown
}

type AppNotificationItem = {
	_id: string
	title: string
	message: string
	type: string
	priority: string
	is_read: boolean
	created_at: Date
	read_at?: Date
	data?: unknown
}

const getPatientUserOrThrow = async (
	userId: string,
	notFoundMessage = 'Patient not found',
	authUser?: AuthUserSnapshot | null,
): Promise<Pick<AuthUserSnapshot, '_id' | 'user_type' | 'profile_id' | 'is_active'>> => {
	// Prefer the authenticated lean snapshot when it is the same principal.
	// is_active is authenticate-time; intentional for request-scoped reuse.
	if (
		authUser &&
		String(authUser._id) === String(userId) &&
		authUser.user_type === UserType.PATIENT
	) {
		if (authUser.is_active === false) {
			throw new ApiError(StatusCodes.FORBIDDEN, 'Account is inactive. Please contact support.')
		}
		return authUser
	}
	const patientUser = await User.findById(userId).select('_id user_type profile_id is_active')
	if (!patientUser || patientUser.user_type !== UserType.PATIENT) {
		throw new ApiError(StatusCodes.NOT_FOUND, notFoundMessage)
	}
	return {
		_id: patientUser._id,
		user_type: String(patientUser.user_type),
		profile_id: patientUser.profile_id,
		is_active: Boolean(patientUser.is_active),
	}
}

const getPatientProfileOrThrow = async (profileId: unknown, notFoundMessage = 'Patient profile not found') => {
	const patientProfile = await PatientProfile.findById(profileId)
	if (!patientProfile) {
		throw new ApiError(StatusCodes.NOT_FOUND, notFoundMessage)
	}
	return patientProfile
}

const ensureClinicalMutationAllowed = (profile: { account_status?: string }) => {
	if (profile.account_status === 'AssignmentConflict') {
		throw new ApiError(StatusCodes.CONFLICT, 'Clinical updates are paused while care assignment is under review')
	}
}

const setNoStore = (res: Response) => {
	res.set('Cache-Control', 'no-store')
}

const sanitizePatientProfileForResponse = <T extends Record<string, any> | null | undefined>(profile: T): T => {
	if (!profile || typeof profile !== 'object') return profile
	const plain = typeof (profile as any).toObject === 'function' ? (profile as any).toObject() : { ...profile }
	delete plain.file_operation_leases
	delete plain.file_purge
	delete plain.assigned_doctor_fence
	delete plain.security_version
	return plain
}

const mapFileUploadError = (error: unknown, fallbackMessage: string): ApiError => {
	if (error instanceof ApiError) return error
	if (error instanceof FileValidationError) {
		return new ApiError(StatusCodes.BAD_REQUEST, error.message)
	}
	if (error instanceof MalwareScanError) {
		if (error.code === 'INFECTED') {
			return new ApiError(StatusCodes.UNPROCESSABLE_ENTITY, error.message)
		}
		return new ApiError(
			StatusCodes.SERVICE_UNAVAILABLE,
			'File security scan is temporarily unavailable. Please try again later.',
		)
	}
	return new ApiError(StatusCodes.BAD_GATEWAY, fallbackMessage)
}

const resolveOptionalAssetDownloadUrl = async (
	input: Parameters<typeof resolveAssetDownloadUrl>[0],
	context: { endpoint: string; field: string },
): Promise<string | null> => {
	try {
		return await resolveAssetDownloadUrl(input)
	} catch (error) {
		if (error instanceof ApiError && error.statusCode === StatusCodes.FORBIDDEN) {
			throw error
		}
		if (error instanceof ApiError && error.statusCode === StatusCodes.NOT_FOUND) {
			if (input.fileAssetId && mongoose.Types.ObjectId.isValid(String(input.fileAssetId))) {
				const existing = await FileAsset.findById(input.fileAssetId)
					.select('hospital_id status deleted_at')
					.lean()
				if (
					existing &&
					existing.status === FileAssetStatus.ACTIVE &&
					!existing.deleted_at &&
					String(existing.hospital_id) !== String(input.hospitalId)
				) {
					throw error
				}
			}
			logger.warn('patient.file_asset_missing_degraded', {
				endpoint: context.endpoint,
				field: context.field,
				fileAssetId: input.fileAssetId ? String(input.fileAssetId) : undefined,
			})
			return null
		}
		throw error
	}
}

/**
 * Notify the assigned doctor that a patient submitted an INR report.
 * Best-effort: never fails the clinical write if notification delivery fails.
 */
const notifyDoctorOfInrReport = async (input: {
	assignedDoctorId: unknown
	patientUserId: unknown
	patientLoginId?: string | null
	patientName?: string | null
	inrValue: number
	isCritical: boolean
	testDate: Date
}) => {
	let doctorLanguage: string | undefined
	const isEligibleDoctorRecipient = async (userId: string) => {
		const recipient = await User.findById(userId)
			.select('is_active user_type profile_id preferred_locale')
			.lean()
		doctorLanguage = recipient?.preferred_locale
		return Boolean(
			recipient?.is_active
			&& recipient.user_type === UserType.DOCTOR
			&& await hasActiveClinicalHospitalAccess(recipient),
		)
	}

	try {
		if (!await isFeatureEnabled('notifications_enabled')) return

		const doctorUserId = getObjectIdString(input.assignedDoctorId)
		if (!doctorUserId) return

		if (!await isEligibleDoctorRecipient(doctorUserId)) return

		let patientLoginId = input.patientLoginId?.trim() || ''
		if (!patientLoginId) {
			const patientAccount = await User.findById(input.patientUserId)
				.select('login_id')
				.lean()
			patientLoginId = String(patientAccount?.login_id ?? '').trim()
		}

		const patientName = (input.patientName ?? '').trim() || 'A patient'
		const title = formatLocalizedTemplate(doctorLanguage, 'New INR report submitted')
		const message = formatLocalizedTemplate(
			doctorLanguage,
			'{patient} submitted an INR of {value}. Open Reports to review against their prescribed target.',
			{ patient: patientName, value: input.inrValue },
		)

		const data = {
			template_key: 'report',
			patient: patientName,
			patient_user_id: String(input.patientUserId),
			patient_login_id: patientLoginId,
			patient_op: patientLoginId,
			inr_value: input.inrValue,
			is_critical: input.isCritical,
			test_date: input.testDate.toISOString(),
			change_type: 'INR_REPORT_SUBMITTED',
		}

		if (!await isFeatureEnabled('notifications_enabled')) return

		const created = await Notification.create({
			user_id: doctorUserId,
			type: NotificationType.REPORT_AVAILABLE,
			priority: NotificationPriority.HIGH,
			title,
			message,
			data,
			push_delivery_required: true,
			expires_at: new Date(Date.now() + 90 * 24 * 60 * 60 * 1000),
		})

		const notificationsEnabled = await isFeatureEnabled('notifications_enabled')
		if (!notificationsEnabled || !await isEligibleDoctorRecipient(doctorUserId)) {
			await cancelNotificationPush(
				String(created._id),
				!notificationsEnabled ? 'notifications_paused' : 'recipient_became_ineligible',
			)
			return
		}

		// Realtime path revalidates active + DOCTOR + clinical hospital before SSE
		// disclosure. Fail closed and cancel push if the recipient is no longer eligible.
		const published = await publishClinicalNotificationToUser(
			doctorUserId,
			'notification',
			{
				id: String(created._id),
				title: created.title,
				message: created.message,
				type: created.type,
				priority: created.priority,
				is_read: created.is_read,
				created_at: created.createdAt,
				data: created.data,
			},
			{ requireUserType: UserType.DOCTOR },
		)
		if (!published) {
			await cancelNotificationPush(String(created._id), 'clinical_realtime_ineligible')
			return
		}

		if (!await isFeatureEnabled('notifications_enabled')) {
			await cancelNotificationPush(String(created._id), 'notifications_paused')
			return
		}
		// Independent outbox boundary: revalidate again before enqueue so push
		// cannot continue after a post-realtime eligibility loss.
		if (!await isEligibleDoctorRecipient(doctorUserId)) {
			await cancelNotificationPush(String(created._id), 'recipient_became_ineligible')
			return
		}
		await enqueueNotificationPush({
			notificationId: String(created._id),
			userId: doctorUserId,
			title: created.title,
			body: created.message,
			data: {
				notification_type: String(created.type),
				patient_login_id: patientLoginId,
				change_type: 'INR_REPORT_SUBMITTED',
			},
		})
	} catch (error) {
		logger.error('notification_delivery.inr_report_to_doctor_failed', {
			errorName: error instanceof Error ? error.name : 'UnknownError',
			patientUserId: String(input.patientUserId),
			assignedDoctorId: String(input.assignedDoctorId ?? ''),
		})
	}
}

const mapNotificationToDoctorUpdateEvent = (notification: any): DoctorUpdateEvent => {
	const rawData = notification?.data
	const mappedData = rawData && (rawData.template_key || rawData.report_id || rawData.review_outcome)
		? {
			...(rawData.template_key ? { template_key: rawData.template_key } : {}),
			...(rawData.date ? { date: rawData.date } : {}),
			...(rawData.doctor ? { doctor: rawData.doctor } : {}),
			...(rawData.report_id ? { report_id: String(rawData.report_id) } : {}),
			...(rawData.review_outcome ? { review_outcome: String(rawData.review_outcome) } : {}),
		}
		: undefined
	return {
		_id: String(notification?._id ?? ''),
		title: notification?.title ?? 'Doctor update',
		message: notification?.message ?? '',
		change_type: rawData?.change_type ?? 'DOCTOR_UPDATE',
		data: mappedData,
		changed_fields: Array.isArray(rawData?.changed_fields)
			? rawData.changed_fields
			: typeof rawData?.changed_fields === 'string'
				? rawData.changed_fields.split(',').map((s: string) => s.trim()).filter(Boolean)
				: [],
		is_read: notification?.is_read === true,
		created_at: notification?.createdAt ? new Date(notification.createdAt) : new Date(0),
		changed_by_doctor_id: rawData?.changed_by_doctor_id,
	}
}

const mapNotificationToAppNotificationItem = (notification: any): AppNotificationItem => ({
	_id: String(notification?._id ?? ''),
	title: notification?.title ?? 'Notification',
	message: notification?.message ?? '',
	type: String(notification?.type ?? 'GENERAL'),
	priority: String(notification?.priority ?? 'MEDIUM'),
	is_read: notification?.is_read === true,
	created_at: notification?.createdAt ? new Date(notification.createdAt) : new Date(0),
	read_at: notification?.read_at ? new Date(notification.read_at) : undefined,
	data: notification?.data,
})

const getDoctorUpdateNotifications = async (
	patientUserId: unknown,
	unreadOnly: boolean,
	limit?: number
) => {
	const notificationQuery: any = {
		user_id: patientUserId,
		type: NotificationType.DOCTOR_UPDATE,
		push_delivery_cancelled_at: { $exists: false },
	}
	if (unreadOnly) {
		notificationQuery.is_read = false
	}

	const notificationCursor = Notification.find(notificationQuery)
		.sort({ createdAt: -1 })
	if (limit && Number.isFinite(limit) && limit > 0) {
		notificationCursor.limit(limit)
	}
	return notificationCursor.lean()
}

const resolvePatientStreamUserOrThrow = (req: Request) =>
	resolveStreamUserOrThrow(req, UserType.PATIENT, hasActiveClinicalHospitalAccess)

export const createPatientNotificationStreamTicket = asyncHandler(async (req: Request, res: Response) => {
	if (!req.user?.session_id || !req.user?.token_id) {
		throw new ApiError(StatusCodes.UNAUTHORIZED, 'Missing authentication token')
	}
	const securityVersion = Number(req.authUser?.security_version || 0)
	const ticket = await createNotificationStreamTicket({
		userId: String(req.user.user_id),
		userType: UserType.PATIENT,
		sessionId: req.user.session_id,
		tokenId: req.user.token_id,
		securityVersion,
	})
	res.status(StatusCodes.OK).json(new ApiResponse(StatusCodes.OK, 'Notification stream ticket created', { ticket }))
})

const homeFields = {
	_id: 1, assigned_doctor_id: 1, hospital_id: 1, demographics: 1, weekly_dosage: 1, health_logs: 1,
	'medical_config.therapy_drug': 1, 'medical_config.therapy_start_date': 1,
	'medical_config.target_inr': 1, 'medical_config.next_review_date': 1, 'medical_config.instructions': 1,
	'inr_history._id': 1, 'inr_history.test_date': 1, 'inr_history.uploaded_at': 1,
	'inr_history.inr_value': 1, 'inr_history.notes': 1, 'inr_history.is_critical': 1,
	'inr_history.review_status': 1,
}

// Scope the read to the authenticated profile and hospital. Each join returns
// only the fields that the home response is allowed to disclose.
async function getPatientHome(req: Request) {
	const user = await getPatientUserOrThrow(req.user.user_id, 'Patient not found', req.authUser)
	const hospitalId = req.authUser?.hospital_id
	if (!hospitalId || !user.profile_id) throw new ApiError(StatusCodes.FORBIDDEN, 'Hospital access required')
	const todayKey = clinicalDateKey(new Date())
	const todayUtc = utcDateFromKey(todayKey)
	const tomorrowUtc = nextUtcDay(todayUtc)
	const [row] = await PatientProfile.aggregate([
		{ $match: {
			_id: new mongoose.Types.ObjectId(user.profile_id),
			hospital_id: new mongoose.Types.ObjectId(hospitalId),
		} },
		{ $project: {
			...homeFields,
			_today_taken: {
				$filter: {
					input: { $ifNull: ['$medical_config.taken_doses', []] },
					as: 'dose',
					cond: { $and: [{ $gte: ['$$dose', todayUtc] }, { $lt: ['$$dose', tomorrowUtc] }] },
				},
			},
		} },
		{ $lookup: {
			from: User.collection.name,
			localField: '_id', foreignField: 'profile_id',
			pipeline: [
				{ $match: { _id: new mongoose.Types.ObjectId(user._id), user_type: UserType.PATIENT, is_active: true } },
				{ $project: { login_id: 1, user_type: 1, user_type_model: 1 } },
			],
			as: 'account',
		} },
		{ $unwind: '$account' },
		{ $lookup: {
			from: User.collection.name,
			localField: 'assigned_doctor_id', foreignField: '_id',
			pipeline: [
				{ $match: { user_type: UserType.DOCTOR } },
				{ $project: { profile_id: 1, user_type_model: 1 } },
			],
			as: 'doctor',
		} },
		{ $lookup: {
			from: DoctorProfile.collection.name,
			localField: 'doctor.profile_id', foreignField: '_id',
			pipeline: [{ $project: { name: 1, hospital_id: 1 } }],
			as: 'doctorProfile',
		} },
	])
	if (!row) throw new ApiError(StatusCodes.NOT_FOUND, 'Patient not found')
	const { account, doctor, doctorProfile, _today_taken, ...fields } = row
	const assigned = doctorProfile[0]
	if (assigned && String(assigned.hospital_id) !== hospitalId) {
		throw new ApiError(StatusCodes.FORBIDDEN, 'Cross-tenant doctor profile access is not allowed')
	}
	// Retain Mongoose defaults for legacy chart entries and weekly schedules.
	const profile = PatientProfile.hydrate(fields, homeFields).toObject()
	const todayDose = {
		...doseRecordForDay(
			{
				medical_config: {
					therapy_start_date: profile.medical_config?.therapy_start_date,
					taken_doses: Array.isArray(_today_taken) ? _today_taken : [],
				},
				weekly_dosage: profile.weekly_dosage,
			},
			todayKey,
			todayKey,
		),
		timezone: config.dosageReminderTimezone,
	}
	return {
		patient: {
			...account,
			profile_id: {
				...profile,
				assigned_doctor_id: doctor.length ? { ...doctor[0], profile_id: assigned ?? null } : null,
			},
		},
		today_dose: todayDose,
	}
}

const fullDoctorProfileFields = {
	_id: 1, name: 1, department: 1, contact_number: 1,
	profile_picture_url: 1, profile_picture_file_asset_id: 1, hospital_id: 1, createdAt: 1,
}

export const getProfile = asyncHandler(async (req: Request, res: Response) => {
	if (req.query.view === 'home') {
		const { patient, today_dose } = await getPatientHome(req)
		setNoStore(res)
		res.status(StatusCodes.OK).json(new ApiResponse(StatusCodes.OK, 'Profile fetched successfully', { patient, today_dose }))
		return
	}
	const userIdStr = String(req.user.user_id)
	if (!mongoose.Types.ObjectId.isValid(userIdStr)) {
		throw new ApiError(StatusCodes.NOT_FOUND, 'Patient not found')
	}

	const [row] = await User.aggregate([
		{ $match: { _id: new mongoose.Types.ObjectId(userIdStr), user_type: UserType.PATIENT } },
		{
			$project: {
				password: 0, salt: 0, password_history: 0, admin_mfa: 0,
				failed_login_attempts: 0, locked_until: 0, last_failed_login_at: 0, security_version: 0,
			},
		},
		{
			$lookup: {
				from: PatientProfile.collection.name,
				localField: 'profile_id',
				foreignField: '_id',
				as: '_profile',
			},
		},
		{ $addFields: { _profileDoc: { $arrayElemAt: ['$_profile', 0] } } },
		{
			$lookup: {
				from: User.collection.name,
				localField: '_profileDoc.assigned_doctor_id',
				foreignField: '_id',
				pipeline: [
					{ $project: { login_id: 1, user_type: 1, user_type_model: 1, profile_id: 1, is_active: 1 } },
				],
				as: '_doctor',
			},
		},
		{
			$lookup: {
				from: DoctorProfile.collection.name,
				localField: '_doctor.profile_id',
				foreignField: '_id',
				pipeline: [{ $project: fullDoctorProfileFields }],
				as: '_doctorProfile',
			},
		},
		{
			$lookup: {
				from: Notification.collection.name,
				let: { uid: '$_id' },
				pipeline: [
					{
						$match: {
							$expr: { $eq: ['$user_id', '$$uid'] },
							type: NotificationType.DOCTOR_UPDATE,
							push_delivery_cancelled_at: { $exists: false },
						},
					},
					{
						$facet: {
							latest: [{ $sort: { createdAt: -1 } }, { $limit: 1 }],
							unread: [{ $match: { is_read: false } }, { $count: 'n' }],
						},
					},
				],
				as: '_doctorUpdates',
			},
		},
		{ $project: { _profile: 0 } },
	])

	if (!row) {
		throw new ApiError(StatusCodes.NOT_FOUND, 'Patient not found')
	}

	const { _profileDoc, _doctor, _doctorProfile, _doctorUpdates, ...patientData } = row
	const hydratedProfile = _profileDoc
		? sanitizePatientProfileForResponse(PatientProfile.hydrate(_profileDoc).toObject())
		: null
	const doctorUser = _doctor?.[0]
	const doctorProfile = _doctorProfile?.[0] ?? null
	if (hydratedProfile) {
		hydratedProfile.assigned_doctor_id = doctorUser
			? { ...doctorUser, profile_id: doctorProfile }
			: null
	}
	patientData.profile_id = hydratedProfile

	const patientProfile = patientData.profile_id
	const assignedDoctor = patientProfile?.assigned_doctor_id
	const assignedDoctorProfile = assignedDoctor?.profile_id
	if (assignedDoctorProfile && (
		!patientProfile.hospital_id ||
		String(assignedDoctorProfile.hospital_id || '') !== String(patientProfile.hospital_id)
	)) {
		throw new ApiError(StatusCodes.FORBIDDEN, 'Cross-tenant doctor profile access is not allowed')
	}
	setNoStore(res)

	const [patientPicUrl, doctorPicUrl] = await Promise.all([
		patientProfile?.profile_picture_url
			? resolveOptionalAssetDownloadUrl({
				fileAssetId: patientProfile.profile_picture_file_asset_id,
				legacyObjectKey: patientProfile.profile_picture_url,
				hospitalId: patientProfile.hospital_id,
				requesterHospitalId: patientProfile.hospital_id,
				ownerUserId: patientData._id,
				patientProfileId: patientProfile._id,
				purpose: FileAssetPurpose.PATIENT_PROFILE_PICTURE,
				legacyEligible: isLegacyFileReferenceEligible(patientProfile.createdAt),
			}, { endpoint: 'getProfile', field: 'profile_picture_url' })
			: Promise.resolve(undefined),
		assignedDoctorProfile?.profile_picture_url
			? resolveOptionalAssetDownloadUrl({
				fileAssetId: assignedDoctorProfile.profile_picture_file_asset_id,
				legacyObjectKey: assignedDoctorProfile.profile_picture_url,
				hospitalId: assignedDoctorProfile.hospital_id,
				requesterHospitalId: patientProfile.hospital_id,
				ownerUserId: assignedDoctor._id,
				purpose: FileAssetPurpose.DOCTOR_PROFILE_PICTURE,
				legacyEligible: isLegacyFileReferenceEligible(assignedDoctorProfile.createdAt),
			}, { endpoint: 'getProfile', field: 'assigned_doctor_id.profile_id.profile_picture_url' })
			: Promise.resolve(undefined),
	])
	if (patientProfile?.profile_picture_url) {
		patientProfile.profile_picture_url = patientPicUrl
	}
	if (assignedDoctorProfile?.profile_picture_url) {
		assignedDoctorProfile.profile_picture_url = doctorPicUrl
	}

	const updatesFacet = _doctorUpdates?.[0]
	const latestDoctorNotification = updatesFacet?.latest?.[0] ?? null
	const unreadDoctorUpdates = Number(updatesFacet?.unread?.[0]?.n ?? 0)

	res.status(StatusCodes.OK).json(new ApiResponse(StatusCodes.OK, 'Profile fetched successfully', {
		patient: patientData,
		doctor_updates: {
			unread_count: unreadDoctorUpdates,
			latest: latestDoctorNotification ? mapNotificationToDoctorUpdateEvent(latestDoctorNotification) : null,
		}
	}))
})

export const getReport = asyncHandler(async (req: Request, res: Response) => {
	if (!req.user) {
		throw new ApiError(StatusCodes.UNAUTHORIZED, 'Unauthorized')
	}

	const patientUser = await getPatientUserOrThrow(req.user.user_id, 'Patient not found', req.authUser)
	const patient = await PatientProfile.findById(patientUser.profile_id).select('hospital_id inr_history health_logs weekly_dosage medical_config')
	if (!patient) {
		throw new ApiError(StatusCodes.NOT_FOUND, 'Patient profile not found')
	}

	// Presign only when explicitly requested (file preview). List/chart UIs
	// should not pay N× FileAsset + S3 signing cost on every home load.
	const query = (req.validatedQuery ?? req.query) as ReportsQueryInput['query']
	const includeUrls = String(query.include_urls ?? '').toLowerCase() === 'true'
	const patientData = sanitizePatientProfileForResponse(patient.toObject())
	const { targetInrMin, targetInrMax } = getSafeInrTargetRange(
		patientData.medical_config?.target_inr,
	)
	const attachTargetRange = (report: any) => ({
		...report,
		target_inr_min: targetInrMin,
		target_inr_max: targetInrMax,
	})
	if (includeUrls && patientData.inr_history && Array.isArray(patientData.inr_history)) {
		const history = patientData.inr_history as any[]
		// Only resolve rows that already expose a file reference (same guard as
		// the previous per-item path) so dangling asset ids cannot 404 the list.
		const resolveIndexes: number[] = []
		const resolveInputs = history.flatMap((report, index) => {
			if (!report.file_url) return []
			resolveIndexes.push(index)
			return [{
				fileAssetId: report.file_asset_id,
				legacyObjectKey: report.file_url,
				hospitalId: patient.hospital_id,
				requesterHospitalId: patient.hospital_id,
				ownerUserId: patientUser._id,
				patientProfileId: patient._id,
				purpose: FileAssetPurpose.INR_REPORT,
				legacyEligible: isLegacyFileReferenceEligible(report.uploaded_at),
			}]
		})
		let urls: (string | null)[]
		try {
			urls = await resolveAssetDownloadUrls(resolveInputs)
		} catch (error) {
			if (error instanceof ApiError && error.statusCode === StatusCodes.NOT_FOUND) {
				urls = await Promise.all(resolveInputs.map((item) =>
					resolveOptionalAssetDownloadUrl(item, { endpoint: 'getReport', field: 'inr_history.file_url' })
				))
			} else {
				throw error
			}
		}
		const urlByHistoryIndex = new Map<number, string | null>()
		resolveIndexes.forEach((historyIndex, i) => {
			urlByHistoryIndex.set(historyIndex, urls[i] ?? null)
		})
		patientData.inr_history = history.map((report, index) => attachTargetRange({
			...report,
			has_file: Boolean(report.file_url || report.file_asset_id),
			file_url: urlByHistoryIndex.has(index) ? urlByHistoryIndex.get(index) : null,
		})) as any
	} else if (patientData.inr_history && Array.isArray(patientData.inr_history)) {
		patientData.inr_history = (patientData.inr_history as any[]).map((report) => attachTargetRange({
			...report,
			has_file: Boolean(report.file_url || report.file_asset_id),
			file_url: null,
		})) as any
	}

	setNoStore(res)
	res.status(StatusCodes.OK).json(new ApiResponse(StatusCodes.OK, 'Report fetched', { report: patientData }))
})

export const submitReport = asyncHandler(async (req: Request<{}, {}, ReportInput['body']>, res: Response) => {
	const { user_id } = req.user
	const patientUser = await getPatientUserOrThrow(user_id, 'Patient not found', req.authUser)
	const patientProfile = await getPatientProfileOrThrow(patientUser.profile_id)
	ensureClinicalMutationAllowed(patientProfile)

	const { inr_value, test_date } = req.body
	const parsed_inr_value = typeof inr_value === 'number' ? inr_value : Number(inr_value)
	if (!Number.isFinite(parsed_inr_value) || parsed_inr_value <= 0 || parsed_inr_value > 20) throw new ApiError(StatusCodes.BAD_REQUEST, 'INR value must be between 0 and 20')

	// Parse the test_date if it's a string (Zod transformation doesn't mutate req.body)
	const parsedTestDate = toUtcMidnight(test_date instanceof Date ? test_date : parseDDMMYYYY(test_date))
	const nextTestDayUtc = nextUtcDay(parsedTestDate)
	if (utcDateOnlyKey(parsedTestDate) > clinicalDateKey(new Date())) {
		throw new ApiError(StatusCodes.BAD_REQUEST, 'A future INR test cannot be submitted')
	}
	if ((patientProfile.inr_history ?? []).some(entry =>
		entry.test_date && utcDateOnlyKey(new Date(entry.test_date)) === utcDateOnlyKey(parsedTestDate)
	)) {
		throw new ApiError(StatusCodes.CONFLICT, 'An INR measurement already exists for this clinical date')
	}

	const file = (req as any).file as Express.Multer.File | undefined

	if (file) {
		const allowed = ['application/pdf', 'image/png', 'image/jpeg', 'image/jpg']
		if (!allowed.includes(file.mimetype)) {
			throw new ApiError(StatusCodes.BAD_REQUEST, 'Invalid file type. Only PDF, PNG, JPEG allowed')
		}
	}
	let uploadedFile: Awaited<ReturnType<typeof uploadTrackedFile>>['metadata'] | undefined
	let fileAsset: Awaited<ReturnType<typeof uploadTrackedFile>>['asset'] | undefined
	let fileOperation: Awaited<ReturnType<typeof acquirePatientFileOperationLease>> | undefined
	if (file) {
		if (!patientProfile.hospital_id) {
			throw new ApiError(StatusCodes.BAD_REQUEST, 'Patient must be assigned to a hospital before uploading files')
		}
		fileOperation = await acquirePatientFileOperationLease(patientProfile._id)
		try {
			const hospitalSegment = String(patientProfile.hospital_id)
			const trackedUpload = await uploadTrackedFile(`hospitals/${hospitalSegment}/patients/${patientUser._id}/reports`, file, {
				hospitalId: patientProfile.hospital_id,
				ownerUserId: patientUser._id,
				patientProfileId: patientProfile._id,
				purpose: FileAssetPurpose.INR_REPORT,
				createdBy: patientUser._id,
			}, fileOperation)
			uploadedFile = trackedUpload.metadata
			fileAsset = trackedUpload.asset
		} catch (error) {
			await fileOperation.release()
			logger.error("Error While Uploading File to object storage", { error: sanitizeLogText(error) })
			throw mapFileUploadError(error, 'Unable to upload report to storage. Please try again later.')
		}
	}

	let patient
	let submittedIsCritical = false
	try {
		await fileOperation?.assertOwned()
		// INR alone does not establish clinical urgency.
		const isCritical = false
		submittedIsCritical = isCritical
		await fileOperation?.assertOwned()
		patient = await PatientProfile.findOneAndUpdate(
			{
				_id: patientUser.profile_id,
				account_status: 'Active',
				'file_purge.state': { $nin: ['PURGING', 'COMPLETE'] },
				inr_history: { $not: { $elemMatch: { test_date: { $gte: parsedTestDate, $lt: nextTestDayUtc } } } },
			},
			{
				$push: {
					inr_history: {
						test_date: parsedTestDate,
						uploaded_at: new Date(),
						inr_value: parsed_inr_value,
						is_critical: isCritical,
						review_status: 'pending',
						file_url: uploadedFile?.key ?? '',
						file_asset_id: fileAsset?._id,
					},
				},
			},
			{ new: true, runValidators: true }
		)
		if (!patient) {
			const current = await PatientProfile.findById(patientUser.profile_id)
				.select('account_status inr_history')
				.lean()
			if (!current) throw new ApiError(StatusCodes.NOT_FOUND, 'Patient profile not found')
			if (current.account_status === 'AssignmentConflict') {
				throw new ApiError(StatusCodes.CONFLICT, 'Clinical updates are paused while care assignment is under review')
			}
			if ((current.inr_history ?? []).some((entry: any) =>
				entry.test_date && utcDateOnlyKey(new Date(entry.test_date)) === utcDateOnlyKey(parsedTestDate))) {
				throw new ApiError(StatusCodes.CONFLICT, 'An INR measurement already exists for this clinical date')
			}
			throw new ApiError(StatusCodes.CONFLICT, 'Patient clinical state changed while the report was being submitted')
		}
	} catch (error) {
		if (fileAsset) await compensateFileAsset(fileAsset, error)
		throw error
	} finally {
		await fileOperation?.release()
	}

	setNoStore(res)
	res.status(StatusCodes.OK).json(new ApiResponse(StatusCodes.OK, 'Report submitted', {
		patient: sanitizePatientProfileForResponse(patient),
	}))

	// Keep doctor portal caches in sync after the clinical response is already
	// on the wire. Entire notify path is fire-and-forget (no awaits on this
	// request handler) so login_id lookup + delivery cannot slow or fail submit.
	const assignedDoctorId = patient.assigned_doctor_id
	const patientUserId = patientUser._id
	const patientName = (patient as any)?.demographics?.name ?? null
	const inrValue = parsed_inr_value
	const isCritical = submittedIsCritical
	const testDate = parsedTestDate
	void (async () => {
		try {
			const patientAccount = await User.findById(patientUserId).select('login_id').lean()
			await notifyDoctorOfInrReport({
				assignedDoctorId,
				patientUserId,
				patientLoginId: patientAccount?.login_id != null
					? String(patientAccount.login_id)
					: null,
				patientName,
				inrValue,
				isCritical,
				testDate,
			})
		} catch (err) {
			logger.error('unhandled_notification_error', {
				errorName: err instanceof Error ? err.name : 'UnknownError',
				patientUserId: String(patientUserId),
			})
		}
	})()
})

function takenDateKeys(dates?: (Date | string)[]) {
	return new Set((dates ?? []).map(date =>
		formatDDMMYYYY(date instanceof Date ? date : new Date(date))
	))
}

const getDoseSchedule = async (profileId: unknown) => {
	const patient = await PatientProfile.findById(profileId)
		.select('medical_config.therapy_start_date medical_config.taken_doses weekly_dosage')
		.lean<{
			medical_config?: { therapy_start_date?: Date; taken_doses?: Date[] }
			weekly_dosage?: Record<string, number>
		}>()
	if (!patient) throw new ApiError(StatusCodes.NOT_FOUND, 'Patient profile not found')
	return patient
}

export const missedDoses = asyncHandler(async (req: Request<{}, {}, {}>, res: Response) => {
	const patientUser = await getPatientUserOrThrow(req.user.user_id, 'Patient not found', req.authUser)
	const patient = await getDoseSchedule(patientUser.profile_id)

	const therapyStart = patient.medical_config?.therapy_start_date
	const dosage = patient.weekly_dosage

	if (!therapyStart || !dosage) {
		throw new ApiError(StatusCodes.BAD_REQUEST, 'Therapy start date or dosage schedule is missing')
	}

	const today = utcDateFromKey(clinicalDateKey(new Date()))
	const yesterday = new Date(today)
	yesterday.setUTCDate(today.getUTCDate() - 1)
	const sevenDaysAgo = new Date(today)
	sevenDaysAgo.setUTCDate(today.getUTCDate() - 7)
	const taken = takenDateKeys(patient.medical_config?.taken_doses)
	const recent_missed_doses: string[] = []
	const remaining_missed: string[] = []
	// The schedule is already chronological. Partition without parsing dates
	// back from display strings or sorting the entire therapy history.
	for (const { date } of getMedicationDatesInRange(therapyStart, yesterday, dosage)) {
		const key = formatDDMMYYYY(date)
		if (taken.has(key)) continue
		if (date >= sevenDaysAgo) recent_missed_doses.push(key)
		else remaining_missed.push(key)
	}

	setNoStore(res)
	res.status(StatusCodes.OK).json(new ApiResponse(StatusCodes.OK, 'Missed doses calculated',
		{ recent_missed_doses, missed_doses: remaining_missed }))
})

export const takeDosage = asyncHandler(async (req: Request<{}, {}, TakeDosageInput['body']>, res: Response) => {
	const patientUser = await getPatientUserOrThrow(req.user.user_id, 'Patient not found', req.authUser)

	const { date } = req.body
	const parsedDate = date instanceof Date ? date : parseDDMMYYYY(date)

	// Normalize the date to midnight for consistent comparison
	const normalizedDate = toUtcMidnight(parsedDate)
	const nextDayUtc = nextUtcDay(normalizedDate)

	// Get the patient profile
	const patient = await getPatientProfileOrThrow(patientUser.profile_id)
	ensureClinicalMutationAllowed(patient)
	const therapyStart = patient.medical_config?.therapy_start_date
	const weeklyDosage = patient.weekly_dosage as any
	if (!therapyStart || !weeklyDosage) {
		throw new ApiError(StatusCodes.BAD_REQUEST, 'Therapy start date or dosage schedule is missing')
	}
	if (utcDateOnlyKey(normalizedDate) < utcDateOnlyKey(new Date(therapyStart))) {
		throw new ApiError(StatusCodes.BAD_REQUEST, 'A dose cannot be recorded before therapy started')
	}
	if (utcDateOnlyKey(normalizedDate) > clinicalDateKey(new Date())) {
		throw new ApiError(StatusCodes.BAD_REQUEST, 'A future dose cannot be marked as taken')
	}
	const dayName = normalizedDate.toLocaleDateString('en-US', { weekday: 'long', timeZone: 'UTC' }).toLowerCase()
	const scheduledDose = Number(weeklyDosage[dayName] ?? 0)
	if (!Number.isFinite(scheduledDose) || scheduledDose <= 0) {
		throw new ApiError(StatusCodes.BAD_REQUEST, 'No dose is scheduled for this date')
	}

	// Check if this date is already marked as taken
	const takenDoses = patient.medical_config?.taken_doses || []
	const alreadyTaken = takenDoses.some((takenDate: Date) => {
		const normalizedTaken = toUtcMidnight(new Date(takenDate))
		return normalizedTaken.getTime() === normalizedDate.getTime()
	})

	if (alreadyTaken) {
		throw new ApiError(StatusCodes.BAD_REQUEST, 'This dose has already been marked as taken')
	}

	// Add the dose to taken_doses using $addToSet to prevent duplicates
	const updatedPatient = await PatientProfile.findOneAndUpdate(
		{
			_id: patientUser.profile_id,
			account_status: 'Active',
			'medical_config.therapy_start_date': { $lt: nextDayUtc },
			[`weekly_dosage.${dayName}`]: { $gt: 0 },
			'medical_config.taken_doses': { $not: { $elemMatch: { $gte: normalizedDate, $lt: nextDayUtc } } },
		},
		{
			$addToSet: {
				'medical_config.taken_doses': normalizedDate,
			},
		},
		{ new: true }
	)
	if (!updatedPatient) {
		const current = await PatientProfile.findById(patientUser.profile_id)
			.select('medical_config.taken_doses medical_config.therapy_start_date weekly_dosage')
			.lean()
		if (current?.medical_config?.taken_doses?.some(dose => utcDateOnlyKey(new Date(dose as unknown as Date)) === utcDateOnlyKey(normalizedDate))) {
			throw new ApiError(StatusCodes.BAD_REQUEST, 'This dose has already been marked as taken')
		}
		throw new ApiError(StatusCodes.CONFLICT, 'The therapy schedule changed while this dose was being recorded')
	}

	setNoStore(res)
	res.status(StatusCodes.OK).json(new ApiResponse(StatusCodes.OK, 'Dosage logged successfully', {
		patient: sanitizePatientProfileForResponse(updatedPatient),
	}))
})

export const getDosageCalendar = asyncHandler(async (req: Request, res: Response) => {
	const patientUser = await getPatientUserOrThrow(req.user.user_id, 'Patient not found', req.authUser)
	const patient = await getDoseSchedule(patientUser.profile_id)

	const therapyStart = patient.medical_config?.therapy_start_date
	const dosage = patient.weekly_dosage

	if (!therapyStart || !dosage) {
		throw new ApiError(StatusCodes.BAD_REQUEST, 'Therapy start date or dosage schedule is missing')
	}

	// Parse query parameters
	const query = (req.validatedQuery ?? req.query) as { months?: string; start_date?: string }
	const monthsParam = query.months ? parseInt(query.months, 10) : 3
	const months = Math.min(Math.max(monthsParam, 1), 6) // Limit between 1 and 6 months
	const startDateParam = query.start_date

	// Calculate date range using end-of-month clamping to avoid rollover bugs
	const todayKey = clinicalDateKey(new Date())
	let rangeEnd: Date
	let rangeStart: Date

	if (startDateParam) {
		rangeEnd = parseStrictDateOnly(startDateParam)!
		rangeStart = subtractUtcMonthsClamped(rangeEnd, months)
	} else {
		// Default range is anchored to the configured clinical day, not the host clock.
		rangeEnd = utcDateFromKey(todayKey)
		rangeStart = subtractUtcMonthsClamped(rangeEnd, months)
	}

	// Don't go before therapy start date (normalized to UTC midnight)
	const therapyStartDate = toUtcMidnight(new Date(therapyStart))
	if (rangeStart < therapyStartDate) {
		rangeStart = therapyStartDate
	}

	// Get all scheduled medication dates in the range
	const allMedicationDates = getMedicationDatesInRange(rangeStart, rangeEnd, dosage)

	const taken = takenDateKeys(patient.medical_config?.taken_doses)

	// Build calendar data in O(D)
	const calendarData = allMedicationDates.map(({ date, dayOfWeek }) => {
		const dateStr = formatDDMMYYYY(date)
		const isTaken = taken.has(dateStr)

		const scheduledDosage = dosage[dayOfWeek] || 0

		return {
			date: dateStr,
			status: isTaken ? 'taken' : (utcDateOnlyKey(date) < todayKey ? 'missed' : 'scheduled'),
			dosage: scheduledDosage,
			day_of_week: dayOfWeek
		}
	})

	setNoStore(res)
	res.status(StatusCodes.OK).json(
		new ApiResponse(StatusCodes.OK, 'Calendar data fetched', {
			dose_history: buildDoseHistory(patient, new Date(), therapyStartDate),
			calendar_data: calendarData,
			date_range: {
				start: formatDDMMYYYY(rangeStart),
				end: formatDDMMYYYY(rangeEnd),
			},
			therapy_start: formatDDMMYYYY(therapyStartDate)
		})
	)
})

export const updateProfile = asyncHandler(async (req: Request<{}, {}, UpdateProfileInput['body']>, res: Response) => {
	const { user_id } = req.user
	const { demographics, medical_history } = req.body

	const user = await getPatientUserOrThrow(user_id, 'Patient not found', req.authUser)

	const currentProfile = await PatientProfile.findById(user.profile_id)
		.select('demographics.phone account_status')
	if (!currentProfile) {
		throw new ApiError(StatusCodes.NOT_FOUND, 'Patient profile not found')
	}

	ensureClinicalMutationAllowed(currentProfile)
	if (currentProfile.account_status !== 'Active') {
		throw new ApiError(StatusCodes.CONFLICT, 'Profile cannot be updated while account is inactive or discharged')
	}

	const updateData: Record<string, unknown> = {}
	const unsetData: Record<string, 1> = {}

	if (demographics) {
		if (demographics.name !== undefined) updateData['demographics.name'] = demographics.name
		if (demographics.age === null) {
			unsetData['demographics.age'] = 1
		} else if (demographics.age !== undefined) {
			updateData['demographics.age'] = demographics.age
		}
		if (demographics.gender !== undefined) updateData['demographics.gender'] = demographics.gender
		if (demographics.phone !== undefined) {
			const currentNormalizedPhone = currentProfile.demographics?.phone
				? normalizeIndianPrimaryPhoneNumber(currentProfile.demographics.phone)
				: undefined
			if (demographics.phone === null || demographics.phone === '') {
				unsetData['demographics.phone'] = 1
				if (currentNormalizedPhone) {
					updateData['demographics.phone_verification'] = { status: 'PENDING' }
				}
			} else {
				updateData['demographics.phone'] = demographics.phone
				if (demographics.phone !== currentNormalizedPhone) {
					updateData['demographics.phone_verification'] = { status: 'PENDING' }
				}
			}
		}
		if (demographics.next_of_kin === null) {
			unsetData['demographics.next_of_kin'] = 1
		} else if (demographics.next_of_kin) {
			if (demographics.next_of_kin.name === null || demographics.next_of_kin.name === '') {
				unsetData['demographics.next_of_kin.name'] = 1
			} else if (demographics.next_of_kin.name !== undefined) {
				updateData['demographics.next_of_kin.name'] = demographics.next_of_kin.name
			}
			if (demographics.next_of_kin.relation === null || demographics.next_of_kin.relation === '') {
				unsetData['demographics.next_of_kin.relation'] = 1
			} else if (demographics.next_of_kin.relation !== undefined) {
				updateData['demographics.next_of_kin.relation'] = demographics.next_of_kin.relation
			}
			if (demographics.next_of_kin.phone === null || demographics.next_of_kin.phone === '') {
				unsetData['demographics.next_of_kin.phone'] = 1
			} else if (demographics.next_of_kin.phone !== undefined) {
				updateData['demographics.next_of_kin.phone'] = demographics.next_of_kin.phone
			}
		}
	}

	if (medical_history !== undefined) {
		updateData.medical_history = medical_history
	}

	const updateOps: Record<string, unknown> = {}
	if (Object.keys(updateData).length > 0) updateOps.$set = updateData
	if (Object.keys(unsetData).length > 0) updateOps.$unset = unsetData

	const updatedProfile = Object.keys(updateOps).length > 0
		? await PatientProfile.findOneAndUpdate(
			{ _id: user.profile_id, account_status: 'Active' },
			updateOps,
			{ new: true, runValidators: true }
		)
		: await PatientProfile.findOne({ _id: user.profile_id, account_status: 'Active' })

	if (!updatedProfile) {
		const latest = await PatientProfile.findById(user.profile_id).select('account_status').lean()
		if (!latest) {
			throw new ApiError(StatusCodes.NOT_FOUND, 'Patient profile not found')
		}
		if (latest.account_status === 'AssignmentConflict') {
			throw new ApiError(StatusCodes.CONFLICT, 'Clinical updates are paused while care assignment is under review')
		}
		throw new ApiError(StatusCodes.CONFLICT, 'Profile cannot be updated while account is inactive or discharged')
	}

	setNoStore(res)
	res.status(StatusCodes.OK).json(
		new ApiResponse(StatusCodes.OK, 'Profile updated successfully', {
			profile: sanitizePatientProfileForResponse(updatedProfile),
		})
	)
})

export const updateHealthLogs = asyncHandler(async (req: Request<{}, {}, UpdateHealthLog["body"]>, res: Response) => {
	const { type, description } = req.body
	const { user_id } = req.user

	const user = await getPatientUserOrThrow(user_id, 'Patient not found', req.authUser)
	const currentProfile = await getPatientProfileOrThrow(user.profile_id)
	ensureClinicalMutationAllowed(currentProfile)

	// Normalize literal null health_logs to an empty array before $push so legacy/corrupt records do not fail.
	await PatientProfile.updateOne(
		{ _id: user.profile_id, account_status: 'Active', health_logs: { $type: 'null' } },
		{ $set: { health_logs: [] } },
	)

	const patientprofile = await PatientProfile.findOneAndUpdate(
		{ _id: user.profile_id, account_status: 'Active' },
		{
			$push: {
				health_logs: {
					_id: new mongoose.Types.ObjectId(),
					type,
					description: description.trim(),
					...(req.body.symptom_codes ? { symptom_codes: req.body.symptom_codes } : {}),
					date: new Date(),
				},
			},
		},
		{ new: true, runValidators: true }
	)
	if (!patientprofile) {
		const current = await PatientProfile.findById(user.profile_id).select('account_status').lean()
		if (!current) throw new ApiError(StatusCodes.NOT_FOUND, 'Patient profile not found')
		if (current.account_status === 'AssignmentConflict') {
			throw new ApiError(StatusCodes.CONFLICT, 'Clinical updates are paused while care assignment is under review')
		}
		throw new ApiError(StatusCodes.CONFLICT, 'Patient clinical state changed while health logs were being updated')
	}

	setNoStore(res)
	res.status(StatusCodes.OK).json(new ApiResponse(StatusCodes.OK, "Health Logs Updated Successfully"))
})

export const updateProfilePicture = asyncHandler(async (req: Request, res: Response) => {
	if (!req.file) {
		throw new ApiError(StatusCodes.BAD_REQUEST, "Image is required for setting up profile picture")
	}
	const allowedMimeTypes = ['image/png', 'image/jpeg', 'image/jpg', 'image/webp']
	if (!allowedMimeTypes.includes(req.file.mimetype)) {
		throw new ApiError(StatusCodes.BAD_REQUEST, 'Invalid file type. Only PNG, JPEG, JPG, and WEBP images are allowed')
	}
	const { user_id } = req.user
	const user = await getPatientUserOrThrow(user_id, 'Patient not found', req.authUser)
	const patientProfile = await getPatientProfileOrThrow(user.profile_id)

	if (!patientProfile.hospital_id) {
		throw new ApiError(StatusCodes.BAD_REQUEST, 'Patient must be assigned to a hospital before uploading files')
	}
	let uploadedFile: Awaited<ReturnType<typeof uploadTrackedFile>>['metadata']
	let fileAsset: Awaited<ReturnType<typeof uploadTrackedFile>>['asset']
	const fileOperation = await acquirePatientFileOperationLease(patientProfile._id)
	try {
		const hospitalSegment = String(patientProfile.hospital_id)
		const trackedUpload = await uploadTrackedFile(`hospitals/${hospitalSegment}/profiles/${user._id}`, req.file, {
			hospitalId: patientProfile.hospital_id,
			ownerUserId: user._id,
			patientProfileId: patientProfile._id,
			purpose: FileAssetPurpose.PATIENT_PROFILE_PICTURE,
			createdBy: user._id,
		}, fileOperation)
		uploadedFile = trackedUpload.metadata
		fileAsset = trackedUpload.asset
	} catch (error) {
		await fileOperation.release()
		logger.error("Error While Uploading profile to object storage", { error: sanitizeLogText(error) })
		throw mapFileUploadError(error, 'Unable to upload profile picture to storage. Please try again later.')
	}

	const previousAssetId = patientProfile.profile_picture_file_asset_id
	try {
		await fileOperation.assertOwned()
		const referenceFilter = previousAssetId
			? { profile_picture_file_asset_id: previousAssetId }
			: { $or: [{ profile_picture_file_asset_id: { $exists: false } }, { profile_picture_file_asset_id: null }] }
		const updated = await PatientProfile.findOneAndUpdate({
			_id: user.profile_id,
			account_status: 'Active',
			'file_purge.state': { $nin: ['PURGING', 'COMPLETE'] },
			...referenceFilter,
		}, {
			profile_picture_url: uploadedFile.key,
			profile_picture_file_asset_id: fileAsset._id,
		}, { new: true })
		if (!updated) throw new ApiError(StatusCodes.CONFLICT, 'Profile picture was changed by another request')
	} catch (error) {
		// Compensate only when the new asset was not committed to the profile.
		await compensateFileAsset(fileAsset, error)
		throw error
	} finally {
		await fileOperation.release()
	}

	// Best-effort retirement of the previous asset; failure must not roll back the new profile picture.
	try {
		await retireReplacedFileAsset({
			fileAssetId: previousAssetId,
			hospitalId: patientProfile.hospital_id,
			ownerUserId: user._id,
			purpose: FileAssetPurpose.PATIENT_PROFILE_PICTURE,
		})
	} catch (error) {
		logger.warn('Failed to retire replaced patient profile picture asset', {
			error: sanitizeLogText(error),
			previousAssetId: previousAssetId ? String(previousAssetId) : undefined,
		})
	}
	res.status(StatusCodes.OK).json(new ApiResponse(StatusCodes.OK, "Profile Picture successfully changed"))
})


export const getDoctorUpdates = asyncHandler(async (
	req: Request<{}, {}, {}, DoctorUpdatesQueryInput['query']>,
	res: Response
) => {
	const patientUser = await getPatientUserOrThrow(req.user.user_id, 'Patient not found', req.authUser)

	const query = (req.validatedQuery ?? req.query) as DoctorUpdatesQueryInput['query']
	const unreadOnly = query.unread_only === 'true'
	const parsedLimit = query.limit ? parseInt(query.limit, 10) : 20
	const limit = Number.isFinite(parsedLimit) ? Math.min(Math.max(parsedLimit, 1), 100) : 20

	const doctorNotifications = await getDoctorUpdateNotifications(patientUser._id, unreadOnly, limit)
	const notificationEvents = doctorNotifications.map(mapNotificationToDoctorUpdateEvent)

	setNoStore(res)
	res.status(StatusCodes.OK).json(new ApiResponse(StatusCodes.OK, 'Doctor updates fetched successfully', {
		updates: notificationEvents.slice(0, limit)
	}))
})

export const getDoctorUpdatesSummary = asyncHandler(async (
	req: Request,
	res: Response
) => {
	const patientUser = await getPatientUserOrThrow(req.user.user_id, 'Patient not found', req.authUser)

	const [summaryFacet] = await Notification.aggregate([
		{
			$match: {
				user_id: new mongoose.Types.ObjectId(String(patientUser._id)),
				type: NotificationType.DOCTOR_UPDATE,
				push_delivery_cancelled_at: { $exists: false },
			},
		},
		{
			$facet: {
				latest: [{ $sort: { createdAt: -1 } }, { $limit: 1 }],
				unread: [{ $match: { is_read: false } }, { $count: 'n' }],
			},
		},
	])
	const latestDoctorNotification = summaryFacet?.latest?.[0] ?? null
	const unreadDoctorUpdates = Number(summaryFacet?.unread?.[0]?.n ?? 0)

	setNoStore(res)
	res.status(StatusCodes.OK).json(new ApiResponse(
		StatusCodes.OK,
		'Doctor updates summary fetched successfully',
		{
			unread_count: unreadDoctorUpdates,
			latest: latestDoctorNotification ? mapNotificationToDoctorUpdateEvent(latestDoctorNotification) : null,
		}
	))
})

export const markDoctorUpdateAsRead = asyncHandler(async (
	req: Request<MarkDoctorUpdateReadInput['params']>,
	res: Response
) => {
	const patientUser = await getPatientUserOrThrow(req.user.user_id, 'Patient not found', req.authUser)
	const { event_id } = req.params

	const baseFilter = {
		_id: event_id,
		user_id: patientUser._id,
		type: NotificationType.DOCTOR_UPDATE,
		push_delivery_cancelled_at: { $exists: false },
	}

	const notification = await Notification.findOneAndUpdate(
		{ ...baseFilter, is_read: false },
		{ $set: { is_read: true, read_at: new Date() } },
		{ new: true }
	)

	if (notification) {
		res.status(StatusCodes.OK).json(new ApiResponse(StatusCodes.OK, 'Doctor update marked as read'))
		return
	}

	// Preserve original read_at timestamp when called idempotently on an already-read update.
	if (await Notification.exists(baseFilter)) {
		res.status(StatusCodes.OK).json(new ApiResponse(StatusCodes.OK, 'Doctor update marked as read'))
		return
	}

	throw new ApiError(StatusCodes.NOT_FOUND, 'Doctor update not found')
})

export const markAllDoctorUpdatesAsRead = asyncHandler(async (
	req: Request,
	res: Response
) => {
	const patientUser = await getPatientUserOrThrow(req.user.user_id, 'Patient not found', req.authUser)
	const markResult = await Notification.updateMany(
		{
			user_id: patientUser._id,
			type: NotificationType.DOCTOR_UPDATE,
			is_read: false,
			push_delivery_cancelled_at: { $exists: false },
		},
		{ is_read: true, read_at: new Date() }
	)
	const markedCount = markResult.modifiedCount ?? 0

	res.status(StatusCodes.OK).json(new ApiResponse(
		StatusCodes.OK,
		'All doctor updates marked as read',
		{ marked_count: markedCount }
	))
})

export const getNotifications = asyncHandler(async (
	req: Request<{}, {}, {}, NotificationsQueryInput['query']>,
	res: Response
) => {
	const patientUser = await getPatientUserOrThrow(req.user.user_id, 'Patient not found', req.authUser)

	const query = (req.validatedQuery ?? req.query) as NotificationsQueryInput['query']
	const parsedPage = query.page ? parseInt(query.page, 10) : 1
	const parsedLimit = query.limit ? parseInt(query.limit, 10) : 20
	const page = Number.isFinite(parsedPage) ? Math.max(parsedPage, 1) : 1
	const limit = Number.isFinite(parsedLimit) ? Math.min(Math.max(parsedLimit, 1), 100) : 20
	const isReadFilter = query.is_read === undefined ? undefined : query.is_read === 'true'

	let notifications: any[]
	let pagination: any
	let unreadCount: number

	if (isReadFilter === false) {
		const pageResult = await notificationService.getUserNotifications(
			String(patientUser._id),
			{ is_read: false },
			{ page, limit }
		)
		notifications = pageResult.notifications
		pagination = pageResult.pagination
		unreadCount = pageResult.pagination.total
	} else {
		const [pageResult, count] = await Promise.all([
			notificationService.getUserNotifications(
				String(patientUser._id),
				{ is_read: isReadFilter },
				{ page, limit }
			),
			Notification.countDocuments({
				user_id: patientUser._id,
				is_read: false,
				push_delivery_cancelled_at: { $exists: false },
			}),
		])
		notifications = pageResult.notifications
		pagination = pageResult.pagination
		unreadCount = count
	}

	setNoStore(res)
	res.status(StatusCodes.OK).json(new ApiResponse(StatusCodes.OK, 'Notifications fetched successfully', {
		notifications: notifications.map(mapNotificationToAppNotificationItem),
		pagination,
		unread_count: unreadCount,
	}))
})

/** Lightweight badge endpoint: count only, no notification list. */
export const getNotificationsUnreadCount = asyncHandler(async (req: Request, res: Response) => {
	const patientUser = await getPatientUserOrThrow(req.user.user_id, 'Patient not found', req.authUser)
	const unreadCount = await Notification.countDocuments({
		user_id: patientUser._id,
		is_read: false,
		push_delivery_cancelled_at: { $exists: false },
	})
	res.status(StatusCodes.OK).json(new ApiResponse(
		StatusCodes.OK,
		'Unread notification count fetched successfully',
		{ unread_count: unreadCount },
	))
})

export const markNotificationAsRead = asyncHandler(async (
	req: Request<MarkNotificationReadInput['params']>,
	res: Response
) => {
	const patientUser = await getPatientUserOrThrow(req.user.user_id, 'Patient not found', req.authUser)
	const { notification_id } = req.params

	const notification = await notificationService.markNotificationRead(
		notification_id,
		String(patientUser._id),
	)
	if (!notification) {
		throw new ApiError(StatusCodes.NOT_FOUND, 'Notification not found')
	}

	res.status(StatusCodes.OK).json(new ApiResponse(StatusCodes.OK, 'Notification marked as read'))
})

export const markAllNotificationsAsRead = asyncHandler(async (
	req: Request,
	res: Response
) => {
	const patientUser = await getPatientUserOrThrow(req.user.user_id, 'Patient not found', req.authUser)
	const markedCount = await notificationService.markAllNotificationsRead(String(patientUser._id))

	res.status(StatusCodes.OK).json(new ApiResponse(
		StatusCodes.OK,
		'All notifications marked as read',
		{ marked_count: markedCount }
	))
})

export const streamNotifications = asyncHandler(async (req: Request, res: Response) => {
	const patientUser = await resolvePatientStreamUserOrThrow(req)
	const result = registerUserNotificationStream(String(patientUser._id), res, {
		ip: req.ip || req.socket.remoteAddress || 'unknown',
	})
	if (result.ok === false) {
		throw new ApiError(
			StatusCodes.TOO_MANY_REQUESTS,
			result.reason === 'user_limit'
				? 'Too many active notification streams for this user'
				: 'Too many active notification streams from this network',
		)
	}
	req.setTimeout(0)
	res.setTimeout(0)
})

function parseDDMMYYYY(date: string | Date): Date {
	if (date instanceof Date) return date
	if (typeof date !== 'string' || !/^\d{2}-\d{2}-\d{4}$/.test(date)) {
		throw new ApiError(StatusCodes.BAD_REQUEST, 'Date must be in DD-MM-YYYY format')
	}
	const parsed = parseStrictDateOnly(date)
	if (!parsed) {
		throw new ApiError(StatusCodes.BAD_REQUEST, 'Date must be a valid calendar date in DD-MM-YYYY format')
	}
	return parsed
}

function clinicalDateKey(date: Date): string {
	return calendarDateKeyInTimeZone(date, config.dosageReminderTimezone)
}

function getMedicationDatesInRange(
	startDate: Date,
	endDate: Date,
	weeklyDosage: Record<string, number>
): Array<{ date: Date; dayOfWeek: string }> {
	const daysMap: Record<number, string> = {
		0: 'sunday',
		1: 'monday',
		2: 'tuesday',
		3: 'wednesday',
		4: 'thursday',
		5: 'friday',
		6: 'saturday',
	}

	const targetDays = Object.entries(weeklyDosage)
		.filter(([, val]) => typeof val === 'number' && val > 0)
		.map(([day]) => day)

	const dates: Array<{ date: Date; dayOfWeek: string }> = []
	let current = toUtcMidnight(startDate)
	const end = toUtcMidnight(endDate)

	while (current <= end) {
		const dayOfWeek = daysMap[current.getUTCDay()]
		if (targetDays.includes(dayOfWeek)) {
			dates.push({
				date: new Date(current),
				dayOfWeek
			})
		}
		current.setUTCDate(current.getUTCDate() + 1)
	}

	return dates
}
