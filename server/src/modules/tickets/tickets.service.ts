import { notFound } from '../../common/errors/AppError';
import { localized, type AppLanguage } from '../../common/utils/i18n';
import { signQrToken } from '../../common/utils/qr';
import { prisma } from '../../db/prisma';

export async function getTicket(userId: bigint, ticketId: bigint, lang: AppLanguage = 'en') {
  const ticket = await prisma.ticket.findFirst({
    where: { id: ticketId, bookingItem: { booking: { userId } } },
    include: {
      bookingItem: {
        include: {
          booking: true,
          ticketType: {
            include: {
              site: {
                include: { photos: { orderBy: { sortOrder: 'asc' }, take: 1 } },
              },
            },
          },
        },
      },
    },
  });

  if (!ticket) throw notFound('TICKET_NOT_FOUND', 'That ticket was not found.');

  const site = ticket.bookingItem.ticketType.site;
  const booking = ticket.bookingItem.booking;

  return {
    id: ticket.id,
    qrToken: ticket.qrToken,
    qrPayload: signQrToken(ticket.qrToken),
    status: ticket.status,
    validForDate: ticket.validForDate,
    usedAt: ticket.usedAt,
    ticketTypeName: ticket.bookingItem.ticketType.name,
    bookingId: booking.id,
    bookingStatus: booking.status,
    visitDate: booking.visitDate,
    site: {
      id: site.id,
      name: localized(lang, site.name, site.nameNe),
      nameNe: site.nameNe,
      address: site.address,
      photoUrl: site.photos[0]?.url ?? null,
      latitude: Number(site.latitude),
      longitude: Number(site.longitude),
    },
  };
}
