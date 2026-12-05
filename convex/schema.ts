import { defineSchema, defineTable } from "convex/server";
import { v } from "convex/values";

/**
 * Convex data model for the Nepal Heritage API.
 *
 * It mirrors `server/prisma/schema.prisma` table for table. Every document also
 * carries the original Postgres `id` (a number) so the REST contract keeps
 * returning numeric ids and existing Flutter URLs such as `/sites/12` work.
 * Internal Convex `_id` values never leave the API.
 *
 * Dates are stored as epoch milliseconds. Decimal columns are numbers.
 */

const s = v.string();
const n = v.number();
const b = v.boolean();
const ns = v.union(v.string(), v.null());
const nn = v.union(v.number(), v.null());
const json = v.any();

export default defineSchema({
  // -------------------------------------------------------------------------
  // Accounts
  // -------------------------------------------------------------------------
  users: defineTable({
    id: n,
    firebaseUid: s,
    name: s,
    email: s,
    emailLower: s,
    phone: ns,
    countryCode: s,
    role: v.union(v.literal("traveler"), v.literal("operator"), v.literal("admin")),
    nickname: ns,
    leaderboardOptIn: b,
    language: v.union(v.literal("en"), v.literal("ne")),
    totalXp: n,
    levelNo: n,
    createdAt: n,
    deletedAt: nn,
  })
    .index("by_legacyId", ["id"])
    .index("by_firebaseUid", ["firebaseUid"])
    .index("by_emailLower", ["emailLower"])
    .index("by_nickname", ["nickname"])
    .index("by_leaderboard", ["leaderboardOptIn", "totalXp"])
    .index("by_role", ["role"])
    .index("by_createdAt", ["createdAt"]),

  deviceTokens: defineTable({
    id: n,
    userId: n,
    fcmToken: s,
    platform: v.union(v.literal("android"), v.literal("ios")),
    createdAt: n,
  })
    .index("by_legacyId", ["id"])
    .index("by_userId", ["userId"])
    .index("by_fcmToken", ["fcmToken"]),

  operatorSites: defineTable({
    id: n,
    userId: n,
    siteId: n,
    createdAt: n,
  })
    .index("by_legacyId", ["id"])
    .index("by_userId", ["userId"])
    .index("by_siteId", ["siteId"])
    .index("by_user_site", ["userId", "siteId"]),

  // -------------------------------------------------------------------------
  // Content
  // -------------------------------------------------------------------------
  sites: defineTable({
    id: n,
    name: s,
    nameNe: ns,
    description: s,
    descriptionNe: ns,
    latitude: n,
    longitude: n,
    address: ns,
    heritageType: s,
    unescoListed: b,
    active: b,
    createdAt: n,
  })
    .index("by_legacyId", ["id"])
    .index("by_active_createdAt", ["active", "createdAt"])
    .index("by_name", ["name"])
    .index("by_heritageType", ["heritageType"])
    .index("by_unescoListed", ["unescoListed"]),

  sitePhotos: defineTable({
    id: n,
    siteId: n,
    url: s,
    sortOrder: n,
    createdAt: n,
  })
    .index("by_legacyId", ["id"])
    .index("by_site_sort", ["siteId", "sortOrder"]),

  hotels: defineTable({
    id: n,
    siteId: n,
    name: s,
    hotelType: v.union(
      v.literal("star"),
      v.literal("tourist_standard"),
      v.literal("resort"),
      v.literal("heritage_boutique"),
      v.literal("lodge"),
      v.literal("homestay"),
    ),
    starGrade: nn,
    locallyOwned: b,
    sponsored: b,
    licenseVerified: b,
    contact: ns,
    url: ns,
    createdAt: n,
  })
    .index("by_legacyId", ["id"])
    .index("by_site_sponsored_name", ["siteId", "sponsored", "name"]),

  routes: defineTable({
    id: n,
    name: s,
    nameNe: ns,
    region: s,
    difficulty: v.union(v.literal("easy"), v.literal("moderate"), v.literal("hard")),
    durationDays: n,
    description: s,
    coverUrl: ns,
    nearestSiteId: nn,
    active: b,
    createdAt: n,
  })
    .index("by_legacyId", ["id"])
    .index("by_active_duration", ["active", "durationDays"])
    .index("by_region", ["region"])
    .index("by_nearestSiteId", ["nearestSiteId"]),

  events: defineTable({
    id: n,
    name: s,
    nameNe: ns,
    description: s,
    startDate: n,
    endDate: n,
    nepaliDateText: s,
    city: s,
    coverUrl: ns,
    verifiedBy: ns,
    verifiedAt: nn,
    active: b,
    createdAt: n,
  })
    .index("by_legacyId", ["id"])
    .index("by_active_startDate", ["active", "startDate"])
    .index("by_active_endDate", ["active", "endDate"])
    .index("by_startDate", ["startDate"]),

  eventDays: defineTable({
    id: n,
    eventId: n,
    dayNumber: n,
    date: n,
    title: s,
    place: s,
    latitude: nn,
    longitude: nn,
    startTime: nn,
    notes: ns,
    createdAt: n,
  })
    .index("by_legacyId", ["id"])
    .index("by_event_day", ["eventId", "dayNumber"]),

  gems: defineTable({
    id: n,
    submittedBy: n,
    clientUuid: ns,
    name: s,
    description: s,
    category: v.union(
      v.literal("viewpoint"),
      v.literal("temple"),
      v.literal("eatery"),
      v.literal("trail"),
      v.literal("other"),
    ),
    latitude: n,
    longitude: n,
    status: v.union(
      v.literal("pending"),
      v.literal("approved"),
      v.literal("rejected"),
      v.literal("needs_changes"),
    ),
    reviewNote: ns,
    reviewedBy: nn,
    reviewedAt: nn,
    createdAt: n,
    originalLatitude: nn,
    originalLongitude: nn,
    accuracyM: nn,
    capturedAt: nn,
    receivedAt: n,
    isMocked: b,
    isSacred: b,
    source: s,
    flags: v.array(s),
    duplicateOf: nn,
    municipality: ns,
    addressText: ns,
    publishedAt: nn,
  })
    .index("by_legacyId", ["id"])
    .index("by_status_createdAt", ["status", "createdAt"])
    .index("by_submitter_createdAt", ["submittedBy", "createdAt"])
    .index("by_submitter_clientUuid", ["submittedBy", "clientUuid"])
    .index("by_status_receivedAt", ["status", "receivedAt"])
    .index("by_reviewedBy", ["reviewedBy"])
    .index("by_createdAt", ["createdAt"]),

  gemPhotos: defineTable({
    id: n,
    gemId: n,
    url: s,
    createdAt: n,
    storageKey: ns,
    processedKey: ns,
    status: s,
    width: nn,
    height: nn,
    bytes: nn,
    sha256: ns,
    archivedKey: ns,
    archivedAt: nn,
  })
    .index("by_legacyId", ["id"])
    .index("by_gemId", ["gemId"])
    .index("by_status", ["status"])
    .index("by_archivedAt", ["archivedAt"]),

  gemStatusEvents: defineTable({
    id: n,
    gemId: n,
    fromStatus: ns,
    toStatus: s,
    actorId: nn,
    reason: ns,
    createdAt: n,
  })
    .index("by_legacyId", ["id"])
    .index("by_gem_createdAt", ["gemId", "createdAt"]),

  // -------------------------------------------------------------------------
  // Commerce
  // -------------------------------------------------------------------------
  ticketTypes: defineTable({
    id: n,
    siteId: n,
    name: s,
    category: v.union(v.literal("nepali"), v.literal("saarc"), v.literal("foreign")),
    priceNpr: n,
    dailyCapacity: nn,
    active: b,
    createdAt: n,
  })
    .index("by_legacyId", ["id"])
    .index("by_site_active_category", ["siteId", "active", "category"]),

  bookings: defineTable({
    id: n,
    userId: n,
    status: v.union(
      v.literal("pending"),
      v.literal("paid"),
      v.literal("cancelled"),
      v.literal("expired"),
      v.literal("refunded"),
    ),
    visitDate: n,
    totalNpr: n,
    holdExpiresAt: n,
    idempotencyKey: ns,
    createdAt: n,
  })
    .index("by_legacyId", ["id"])
    .index("by_user_createdAt", ["userId", "createdAt"])
    .index("by_status_holdExpiresAt", ["status", "holdExpiresAt"])
    .index("by_legacyIdempotencyKey", ["idempotencyKey"]),

  bookingItems: defineTable({
    id: n,
    bookingId: n,
    ticketTypeId: n,
    quantity: n,
    unitPriceNpr: n,
    createdAt: n,
  })
    .index("by_legacyId", ["id"])
    .index("by_bookingId", ["bookingId"])
    .index("by_ticketTypeId", ["ticketTypeId"]),

  payments: defineTable({
    id: n,
    bookingId: n,
    gateway: v.union(v.literal("esewa"), v.literal("khalti")),
    gatewayTxnId: ns,
    idempotencyKey: s,
    amountNpr: n,
    status: v.union(
      v.literal("initiated"),
      v.literal("success"),
      v.literal("failed"),
      v.literal("refunded"),
    ),
    flow: s,
    esewaBookingId: ns,
    esewaCorrelationId: ns,
    createdAt: n,
    updatedAt: n,
  })
    .index("by_legacyId", ["id"])
    .index("by_booking_createdAt", ["bookingId", "createdAt"])
    .index("by_gatewayTxnId", ["gatewayTxnId"])
    .index("by_legacyIdempotencyKey", ["idempotencyKey"])
    .index("by_esewaCorrelationId", ["esewaCorrelationId"])
    .index("by_esewaBookingId", ["esewaBookingId"])
    .index("by_createdAt", ["createdAt"]),

  paymentEvents: defineTable({
    id: n,
    paymentId: n,
    eventType: s,
    payloadHash: s,
    rawPayload: json,
    signatureValid: b,
    receivedAt: n,
  })
    .index("by_legacyId", ["id"])
    .index("by_paymentId", ["paymentId"]),

  tickets: defineTable({
    id: n,
    bookingItemId: n,
    qrToken: s,
    status: v.union(
      v.literal("valid"),
      v.literal("used"),
      v.literal("expired"),
      v.literal("cancelled"),
    ),
    validForDate: n,
    usedAt: nn,
    scannedBy: nn,
    createdAt: n,
  })
    .index("by_legacyId", ["id"])
    .index("by_bookingItemId", ["bookingItemId"])
    .index("by_qrToken", ["qrToken"])
    .index("by_scannedBy", ["scannedBy"]),

  // -------------------------------------------------------------------------
  // Progress and audit
  // -------------------------------------------------------------------------
  visits: defineTable({
    id: n,
    userId: n,
    siteId: n,
    ticketId: n,
    visitedAt: n,
  })
    .index("by_legacyId", ["id"])
    .index("by_user_visitedAt", ["userId", "visitedAt"])
    .index("by_siteId", ["siteId"])
    .index("by_ticketId", ["ticketId"]),

  xpEvents: defineTable({
    id: n,
    userId: n,
    type: v.union(
      v.literal("site_visit"),
      v.literal("event_checkin"),
      v.literal("trek_complete"),
      v.literal("gem_approved"),
      v.literal("package_complete"),
      v.literal("review"),
    ),
    sourceId: n,
    points: n,
    createdAt: n,
  })
    .index("by_legacyId", ["id"])
    .index("by_user_createdAt", ["userId", "createdAt"])
    .index("by_user_type_sourceId", ["userId", "type", "sourceId"])
    .index("by_createdAt", ["createdAt"]),

  levels: defineTable({
    id: n,
    levelNo: n,
    name: s,
    xpRequired: n,
    createdAt: n,
  })
    .index("by_legacyId", ["id"])
    .index("by_levelNo", ["levelNo"]),

  badges: defineTable({
    id: n,
    code: s,
    name: s,
    description: s,
    rule: s,
    createdAt: n,
  })
    .index("by_legacyId", ["id"])
    .index("by_code", ["code"]),

  userBadges: defineTable({
    id: n,
    userId: n,
    badgeId: n,
    earnedAt: n,
  })
    .index("by_legacyId", ["id"])
    .index("by_user_earnedAt", ["userId", "earnedAt"])
    .index("by_badgeId", ["badgeId"])
    .index("by_user_badge", ["userId", "badgeId"]),

  auditLogs: defineTable({
    id: n,
    actorId: nn,
    action: s,
    targetType: s,
    targetId: n,
    details: json,
    createdAt: n,
  })
    .index("by_legacyId", ["id"])
    .index("by_actor_createdAt", ["actorId", "createdAt"])
    .index("by_target", ["targetType", "targetId"])
    .index("by_createdAt", ["createdAt"]),

  // -------------------------------------------------------------------------
  // Friends and chat
  // -------------------------------------------------------------------------
  friendships: defineTable({
    id: n,
    userAId: n,
    userBId: n,
    createdAt: n,
  })
    .index("by_legacyId", ["id"])
    .index("by_pair", ["userAId", "userBId"])
    .index("by_userBId", ["userBId"]),

  friendRequests: defineTable({
    id: n,
    requesterId: n,
    recipientId: n,
    userLowId: n,
    userHighId: n,
    status: v.union(v.literal("pending"), v.literal("accepted"), v.literal("declined")),
    createdAt: n,
    updatedAt: n,
  })
    .index("by_legacyId", ["id"])
    .index("by_pair", ["userLowId", "userHighId"])
    .index("by_recipient_status", ["recipientId", "status"])
    .index("by_requester_status", ["requesterId", "status"]),

  conversations: defineTable({
    id: n,
    userLowId: n,
    userHighId: n,
    createdAt: n,
    updatedAt: n,
  })
    .index("by_legacyId", ["id"])
    .index("by_pair", ["userLowId", "userHighId"])
    .index("by_userHighId", ["userHighId"]),

  conversationReads: defineTable({
    id: n,
    conversationId: n,
    userId: n,
    unreadCount: n,
    lastReadAt: nn,
    createdAt: n,
  })
    .index("by_legacyId", ["id"])
    .index("by_conversation_user", ["conversationId", "userId"])
    .index("by_userId", ["userId"]),

  messages: defineTable({
    id: n,
    conversationId: n,
    senderId: n,
    body: s,
    kind: v.union(v.literal("text"), v.literal("share")),
    payload: json,
    createdAt: n,
  })
    .index("by_legacyId", ["id"])
    .index("by_conversation_createdAt", ["conversationId", "createdAt"])
    .index("by_senderId", ["senderId"]),

  // -------------------------------------------------------------------------
  // Infrastructure
  // -------------------------------------------------------------------------
  counters: defineTable({
    key: s,
    value: n,
  }).index("by_key", ["key"]),

  rateLimits: defineTable({
    key: s,
    windowStart: n,
    count: n,
  }).index("by_key_window", ["key", "windowStart"]),
});
