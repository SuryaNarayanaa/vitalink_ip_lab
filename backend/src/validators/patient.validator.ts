import { symptomCodes, symptoms } from '@alias/constants/localization'
import { z } from 'zod'
import { HealthLog } from '.'
import { primaryPhoneNumberSchema } from './phone.validator'
import { parseStrictDateOnly } from '@alias/utils/dateOnly'

const ddmmyyyy = z.string('Date should be a string')
    .regex(/^\d{2}-\d{2}-\d{4}$/, 'Date must be in DD-MM-YYYY format')
    .transform((val, ctx) => {
        const date = parseStrictDateOnly(val)
        if (!date) {
            ctx.addIssue({ code: 'custom', message: 'Date must be a valid calendar date' })
            return z.NEVER
        }
        return date
    })

const inrValueSchema = z.union([
    z.number('INR value must be a number').refine(value => Number.isFinite(value), 'INR value must be a finite number'),
    z.string('INR value must be a string').trim().regex(/^\d+(?:\.\d+)?$/, 'INR value must be a positive decimal').transform(Number),
]).refine(value => Number.isFinite(value) && value > 0 && value <= 20, 'INR value must be between 0 and 20')

const clearablePrimaryPhoneNumberSchema = z.union([
    z.literal(''),
    z.null(),
    primaryPhoneNumberSchema,
]).optional()

export const reportsQuerySchema = z.object({
    query: z.object({
        include_urls: z.enum(['true', 'false']).optional(),
    }).strict()
})
export type ReportsQueryInput = z.infer<typeof reportsQuerySchema>

export const reportSchema = z.object({
    body: z.object({
        inr_value: inrValueSchema,
        test_date: ddmmyyyy,
    }).strict()
})
export type ReportInput = z.infer<typeof reportSchema>

export const takeDosageSchema = z.object({
    body: z.object({
        date: ddmmyyyy,
    }).strict()
})
export type TakeDosageInput = z.infer<typeof takeDosageSchema>

export const dosageCalendarQuerySchema = z.object({
    query: z.object({
        months: z.string().regex(/^[1-9]\d{0,2}$/, 'months must be a positive integer').optional(),
        start_date: z.string().refine(value => Boolean(parseStrictDateOnly(value)), 'start_date must be a valid calendar date in DD-MM-YYYY or YYYY-MM-DD format').optional(),
    }).strict()
})


export const updateHealthLogSchema = z.object({
    body: z.object({
        type: z.enum(HealthLog, "The Health Log Type should be a valid One"),
        description: z.string("Description Should be a string").trim().min(1, 'Description must not be empty').max(2000, 'Description is too long'),
        symptom_codes: z.array(z.enum(symptomCodes)).min(1).max(symptomCodes.length).optional(),
    }).strict().refine(({ type, description, symptom_codes: codes }) => {
        if (!codes) return true
        const prefix = codes.map(code => symptoms[code]).join(', ')
        return type === HealthLog.SIDE_EFFECT && new Set(codes).size === codes.length &&
            (description === prefix || description.startsWith(prefix + '\n\nAdditional details: '))
    }, 'Symptom codes must match the side-effect description')
})

export type UpdateHealthLog = z.infer<typeof updateHealthLogSchema>


export const updateProfileSchema = z.object({
    body: z.object({
        demographics: z.object({
            name: z.string().trim().min(1, "Name is required").max(200, "Name is too long").optional(),
            age: z.union([z.number().int().positive().max(120, "Age must be at most 120"), z.null()]).optional(),
            gender: z.enum(["Male", "Female", "Other"]).optional(),
            phone: clearablePrimaryPhoneNumberSchema,
            next_of_kin: z.object({
                name: z.union([z.string().trim().max(200, "Next of kin name is too long"), z.null()]).optional(),
                relation: z.union([z.string().trim().max(100, "Next of kin relation is too long"), z.null()]).optional(),
                phone: z.union([z.string().trim().max(30, "Next of kin phone is too long"), z.null()]).optional()
            }).strict().nullable().optional()
        }).strict().optional(),
        medical_history: z.array(z.object({
            diagnosis: z.string().trim().max(500).optional(),
            duration_value: z.number().finite().positive().optional(),
            duration_unit: z.enum(['Days', 'Weeks', 'Months', 'Years']).optional()
        }).strict()).max(50).optional(),
    }).strict()
})

export type UpdateProfileInput = z.infer<typeof updateProfileSchema>

export const doctorUpdatesQuerySchema = z.object({
    query: z.object({
        unread_only: z.enum(['true', 'false']).optional(),
        limit: z.string().regex(/^\d+$/, 'Limit should be a valid number').optional(),
    }).strict()
})

export type DoctorUpdatesQueryInput = z.infer<typeof doctorUpdatesQuerySchema>

export const markDoctorUpdateReadSchema = z.object({
    params: z.object({
        event_id: z.string('event_id should be a valid string').regex(/^[a-f\d]{24}$/i, 'event_id must be a valid ObjectId')
    }).strict()
})

export type MarkDoctorUpdateReadInput = z.infer<typeof markDoctorUpdateReadSchema>

export const notificationsQuerySchema = z.object({
    query: z.object({
        page: z.string().regex(/^\d+$/, 'page should be a valid number').optional(),
        limit: z.string().regex(/^\d+$/, 'limit should be a valid number').optional(),
        is_read: z.enum(['true', 'false']).optional(),
    }).strict()
})

export type NotificationsQueryInput = z.infer<typeof notificationsQuerySchema>

export const markNotificationReadSchema = z.object({
    params: z.object({
        notification_id: z.string('notification_id should be a valid string').regex(/^[a-f\d]{24}$/i, 'notification_id must be a valid ObjectId')
    }).strict()
})

export type MarkNotificationReadInput = z.infer<typeof markNotificationReadSchema>
