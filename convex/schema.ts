import { defineSchema, defineTable } from "convex/server";
import { v } from "convex/values";

const role = v.union(v.literal("traveler"), v.literal("operator"), v.literal("admin"));
const language = v.union(v.literal("en"), v.literal("ne"));
const platform = v.union(v.literal("android"), v.literal("ios"));
const hotelType = v.union(
  v.literal("star"),
  v.literal("tourist_standard"),
  v.literal("resort"),
  v.literal("heritage_boutique"),
  v.literal("lodge"),
  v.literal("homestay"),
);
const difficulty = v.union(v.literal("easy"), v.literal("moderate"), v.literal("hard"));
const gemCategory = v.union(
  v.literal("viewpoint"),
  v.literal("temple"),
  v.literal("eatery"),
  v.literal("trail"),
  v.literal("other"),
);
const gemStatus = v.union(
  v.literal("pending"),
  v.literal("approved"),
  v.literal("rejected"),
  v.literal("needs_changes"),
);
const ticketCategory = v.union(v.literal("nepali"), v.literal("saarc"), v.literal("foreign"));
const bookingStatus = v.union(
  v.literal("pending"),
  v.literal("paid"),
  v.literal("cancelled"),
  v.literal("expired"),
  v.literal("refunded"),
);
const gateway = v.union(v.literal("esewa"), v.literal("khalti"));
const paymentStatus = v.union(
  v.literal("initiated"),
  v.literal("success"),
  v.literal("failed"),
  v.literal("refunded"),
);
const ticketStatus = v.union(
  v.literal("valid"),
  v.literal("used"),
  v.literal("expired"),
  v.literal("cancelled"),
);
const xpType = v.union(
  v.literal("site_visit"),
  v.literal("event_checkin"),
  v.literal("trek_complete"),
  v.literal("gem_approved"),
  v.literal("package_complete"),
  v.literal("review"),
);
const friendRequestStatus = v.union(
  v.literal("pending"),
  v.literal("accepted"),
  v.literal("declined"),
);
const messageKind = v.union(v.literal("text"), v.literal("share"));
const notificationType = v.union(
  v.literal("friend_request"),
  v.literal("friend_accepted"),
  v.literal("festival"),
  v.literal("gem_approved"),
  v.literal("system"),
);

export default defineSchema({
  counters: defineTable({
    name: v.string(),
    value: v.number(),
  }).index("by_name", ["name"]),

  users: defineTable({
    id: v.number(),
    firebaseUid: v.string(),
    name: v.string(),
    email: v.string(),
    phone: v.optional(v.string()),
    countryCode: v.string(),
    role,
    nickname: v.optional(v.string()),
    leaderboardOptIn: v.boolean(),
    language,
    totalXp: v.number(),
    levelNo: v.number(),
    createdAt: v.number(),
    deletedAt: v.optional(v.number()),
  })
    .index("by_numeric_id", ["id"])
    .index("by_firebase_uid", ["firebaseUid"])
    .index("by_email", ["email"])
    .index("by_nickname", ["nickname"])
    .index("by_leaderboard", ["leaderboardOptIn", "totalXp"]),

  deviceTokens: defineTable({
    id: v.number(),
    userId: v.number(),
    fcmToken: v.string(),
    platform,
    createdAt: v.number(),
  })
    .index("by_numeric_id", ["id"])
    .index("by_user", ["userId"])
    .index("by_token", ["fcmToken"]),

  notifications: defineTable({
    id: v.number(),
    userId: v.number(),
    type: notificationType,
    title: v.string(),
    body: v.string(),
    route: v.optional(v.string()),
    data: v.optional(v.any()),
    readAt: v.optional(v.number()),
    createdAt: v.number(),
  })
    .index("by_numeric_id", ["id"])
    .index("by_user_created", ["userId", "createdAt"])
    .index("by_user_read", ["userId", "readAt"]),

  operatorSites: defineTable({
    userId: v.number(),
    siteId: v.number(),
    createdAt: v.number(),
  })
    .index("by_user", ["userId"])
    .index("by_site", ["siteId"])
    .index("by_pair", ["userId", "siteId"]),

  sites: defineTable({
    id: v.number(),
    name: v.string(),
    nameNe: v.optional(v.string()),
    description: v.string(),
    descriptionNe: v.optional(v.string()),
    latitude: v.number(),
    longitude: v.number(),
    address: v.optional(v.string()),
    heritageType: v.string(),
    unescoListed: v.boolean(),
    active: v.boolean(),
    createdAt: v.number(),
  })
    .index("by_numeric_id", ["id"])
    .index("by_active", ["active"])
    .index("by_name", ["name"])
    .index("by_heritage", ["heritageType"])
    .index("by_unesco", ["unescoListed"]),

  sitePhotos: defineTable({
    id: v.number(),
    siteId: v.number(),
    url: v.string(),
    sortOrder: v.number(),
    createdAt: v.number(),
  })
    .index("by_numeric_id", ["id"])
    .index("by_site", ["siteId", "sortOrder"]),

  hotels: defineTable({
    id: v.number(),
    siteId: v.number(),
    name: v.string(),
    hotelType,
    starGrade: v.optional(v.number()),
    locallyOwned: v.boolean(),
    sponsored: v.boolean(),
    licenseVerified: v.boolean(),
    contact: v.optional(v.string()),
    url: v.optional(v.string()),
    createdAt: v.number(),
  })
    .index("by_numeric_id", ["id"])
    .index("by_site", ["siteId"]),

  routes: defineTable({
    id: v.number(),
    name: v.string(),
    nameNe: v.optional(v.string()),
    region: v.string(),
    difficulty,
    durationDays: v.number(),
    description: v.string(),
    coverUrl: v.optional(v.string()),
    nearestSiteId: v.optional(v.number()),
    active: v.boolean(),
    createdAt: v.number(),
  })
    .index("by_numeric_id", ["id"])
    .index("by_active", ["active"])
    .index("by_region", ["region"]),

  events: defineTable({
    id: v.number(),
    name: v.string(),
    nameNe: v.optional(v.string()),
    description: v.string(),
    startDate: v.number(),
    endDate: v.number(),
    nepaliDateText: v.string(),
    city: v.string(),
    coverUrl: v.optional(v.string()),
    verifiedBy: v.optional(v.string()),
    verifiedAt: v.optional(v.number()),
    active: v.boolean(),
    createdAt: v.number(),
  })
    .index("by_numeric_id", ["id"])
    .index("by_active", ["active"])
    .index("by_start", ["startDate", "endDate"]),

  eventDays: defineTable({
    id: v.number(),
    eventId: v.number(),
    dayNumber: v.number(),
    date: v.number(),
    title: v.string(),
    place: v.string(),
    latitude: v.optional(v.number()),
    longitude: v.optional(v.number()),
    startTime: v.optional(v.number()),
    notes: v.optional(v.string()),
    createdAt: v.number(),
  })
    .index("by_numeric_id", ["id"])
    .index("by_event", ["eventId", "dayNumber"]),

  gems: defineTable({
    id: v.number(),
    submittedBy: v.number(),
    clientUuid: v.optional(v.string()),
    name: v.string(),
    description: v.string(),
    category: gemCategory,
    latitude: v.number(),
    longitude: v.number(),
    status: gemStatus,
    reviewNote: v.optional(v.string()),
    reviewedBy: v.optional(v.number()),
    reviewedAt: v.optional(v.number()),
    createdAt: v.number(),
    originalLatitude: v.optional(v.number()),
    originalLongitude: v.optional(v.number()),
    accuracyM: v.optional(v.number()),
    capturedAt: v.optional(v.number()),
    receivedAt: v.number(),
    isMocked: v.boolean(),
    isSacred: v.boolean(),
    source: v.string(),
    flags: v.array(v.string()),
    duplicateOf: v.optional(v.number()),
    municipality: v.optional(v.string()),
    addressText: v.optional(v.string()),
    publishedAt: v.optional(v.number()),
  })
    .index("by_numeric_id", ["id"])
    .index("by_status_created", ["status", "createdAt"])
    .index("by_submitted", ["submittedBy", "createdAt"])
    .index("by_client_uuid", ["submittedBy", "clientUuid"])
    .index("by_status_received", ["status", "receivedAt"]),

  gemPhotos: defineTable({
    id: v.number(),
    gemId: v.number(),
    url: v.string(),
    createdAt: v.number(),
    storageKey: v.optional(v.string()),
    processedKey: v.optional(v.string()),
    status: v.string(),
    width: v.optional(v.number()),
    height: v.optional(v.number()),
    bytes: v.optional(v.number()),
    sha256: v.optional(v.string()),
    archivedKey: v.optional(v.string()),
    archivedAt: v.optional(v.number()),
  })
    .index("by_numeric_id", ["id"])
    .index("by_gem", ["gemId"])
    .index("by_status", ["status"]),

  gemStatusEvents: defineTable({
    id: v.number(),
    gemId: v.number(),
    fromStatus: v.optional(gemStatus),
    toStatus: gemStatus,
    actorId: v.optional(v.number()),
    reason: v.optional(v.string()),
    createdAt: v.number(),
  }).index("by_gem", ["gemId", "createdAt"]),

  ticketTypes: defineTable({
    id: v.number(),
    siteId: v.number(),
    name: v.string(),
    category: ticketCategory,
    priceNpr: v.number(),
    dailyCapacity: v.optional(v.number()),
    active: v.boolean(),
    createdAt: v.number(),
  })
    .index("by_numeric_id", ["id"])
    .index("by_site", ["siteId"])
    .index("by_site_active", ["siteId", "active"]),

  bookings: defineTable({
    id: v.number(),
    userId: v.number(),
    status: bookingStatus,
    visitDate: v.number(),
    totalNpr: v.number(),
    holdExpiresAt: v.number(),
    idempotencyKey: v.optional(v.string()),
    createdAt: v.number(),
  })
    .index("by_numeric_id", ["id"])
    .index("by_user", ["userId", "createdAt"])
    .index("by_status_hold", ["status", "holdExpiresAt"])
    .index("by_idempotency", ["idempotencyKey"]),

  bookingItems: defineTable({
    id: v.number(),
    bookingId: v.number(),
    ticketTypeId: v.number(),
    quantity: v.number(),
    unitPriceNpr: v.number(),
    createdAt: v.number(),
  })
    .index("by_numeric_id", ["id"])
    .index("by_booking", ["bookingId"])
    .index("by_ticket_type", ["ticketTypeId"]),

  payments: defineTable({
    id: v.number(),
    bookingId: v.number(),
    gateway,
    gatewayTxnId: v.optional(v.string()),
    idempotencyKey: v.string(),
    amountNpr: v.number(),
    status: paymentStatus,
    flow: v.string(),
    esewaBookingId: v.optional(v.string()),
    esewaCorrelationId: v.optional(v.string()),
    checkoutToken: v.optional(v.string()),
    createdAt: v.number(),
    updatedAt: v.number(),
  })
    .index("by_numeric_id", ["id"])
    .index("by_booking", ["bookingId"])
    .index("by_gateway_txn", ["gatewayTxnId"])
    .index("by_idempotency", ["idempotencyKey"])
    .index("by_correlation", ["esewaCorrelationId"]),

  paymentEvents: defineTable({
    id: v.number(),
    paymentId: v.number(),
    eventType: v.string(),
    payloadHash: v.string(),
    rawPayload: v.any(),
    signatureValid: v.boolean(),
    receivedAt: v.number(),
  }).index("by_payment", ["paymentId"]),

  tickets: defineTable({
    id: v.number(),
    bookingItemId: v.number(),
    qrToken: v.string(),
    status: ticketStatus,
    validForDate: v.number(),
    usedAt: v.optional(v.number()),
    scannedBy: v.optional(v.number()),
    createdAt: v.number(),
  })
    .index("by_numeric_id", ["id"])
    .index("by_item", ["bookingItemId"])
    .index("by_qr", ["qrToken"])
    .index("by_scanner", ["scannedBy"]),

  visits: defineTable({
    id: v.number(),
    userId: v.number(),
    siteId: v.number(),
    ticketId: v.number(),
    visitedAt: v.number(),
  })
    .index("by_numeric_id", ["id"])
    .index("by_user", ["userId"])
    .index("by_site", ["siteId"])
    .index("by_ticket", ["ticketId"]),

  xpEvents: defineTable({
    id: v.number(),
    userId: v.number(),
    type: xpType,
    sourceId: v.number(),
    points: v.number(),
    createdAt: v.number(),
  })
    .index("by_numeric_id", ["id"])
    .index("by_user_created", ["userId", "createdAt"])
    .index("by_unique", ["userId", "type", "sourceId"])
    .index("by_created", ["createdAt"]),

  levels: defineTable({
    levelNo: v.number(),
    name: v.string(),
    xpRequired: v.number(),
    createdAt: v.number(),
  }).index("by_level", ["levelNo"]),

  badges: defineTable({
    id: v.number(),
    code: v.string(),
    name: v.string(),
    description: v.string(),
    rule: v.string(),
    createdAt: v.number(),
  }).index("by_code", ["code"]),

  userBadges: defineTable({
    userId: v.number(),
    badgeId: v.number(),
    earnedAt: v.number(),
  })
    .index("by_user", ["userId"])
    .index("by_badge", ["badgeId"])
    .index("by_pair", ["userId", "badgeId"]),

  auditLogs: defineTable({
    id: v.number(),
    actorId: v.optional(v.number()),
    action: v.string(),
    targetType: v.string(),
    targetId: v.number(),
    details: v.optional(v.any()),
    createdAt: v.number(),
  })
    .index("by_actor", ["actorId", "createdAt"])
    .index("by_target", ["targetType", "targetId"]),

  friendships: defineTable({
    id: v.number(),
    userAId: v.number(),
    userBId: v.number(),
    createdAt: v.number(),
  })
    .index("by_pair", ["userAId", "userBId"])
    .index("by_b", ["userBId"]),

  friendRequests: defineTable({
    id: v.number(),
    requesterId: v.number(),
    recipientId: v.number(),
    userLowId: v.number(),
    userHighId: v.number(),
    status: friendRequestStatus,
    createdAt: v.number(),
    updatedAt: v.number(),
  })
    .index("by_pair", ["userLowId", "userHighId"])
    .index("by_recipient", ["recipientId", "status"])
    .index("by_requester", ["requesterId", "status"]),

  conversations: defineTable({
    id: v.number(),
    userLowId: v.number(),
    userHighId: v.number(),
    createdAt: v.number(),
    updatedAt: v.number(),
  })
    .index("by_pair", ["userLowId", "userHighId"])
    .index("by_low", ["userLowId"])
    .index("by_high", ["userHighId"]),

  conversationReads: defineTable({
    conversationId: v.number(),
    userId: v.number(),
    unreadCount: v.number(),
    lastReadAt: v.optional(v.number()),
    createdAt: v.number(),
  })
    .index("by_pair", ["conversationId", "userId"])
    .index("by_user", ["userId"]),

  messages: defineTable({
    id: v.number(),
    conversationId: v.number(),
    senderId: v.number(),
    body: v.string(),
    kind: messageKind,
    payload: v.any(),
    createdAt: v.number(),
  })
    .index("by_numeric_id", ["id"])
    .index("by_conversation", ["conversationId", "createdAt"])
    .index("by_sender", ["senderId"]),
});
