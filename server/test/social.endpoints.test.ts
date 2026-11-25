import type { Request, Response } from 'express';
import type { RequestHandler } from 'express';
import { beforeEach, describe, expect, it, vi } from 'vitest';

vi.mock('../src/modules/social/social.service', () => ({
  listFriends: vi.fn(),
  addFriend: vi.fn(),
  acceptFriendRequest: vi.fn(),
  declineFriendRequest: vi.fn(),
  removeFriend: vi.fn(),
  listConversations: vi.fn(),
  createConversation: vi.fn(),
  listMessages: vi.fn(),
  sendMessage: vi.fn(),
  markRead: vi.fn(),
}));

import {
  acceptRequest,
  add,
  conversations,
  friends,
  postMessage,
  startConversation,
} from '../src/modules/social/social.controller';
import {
  acceptFriendRequest,
  addFriend,
  createConversation,
  listConversations,
  listFriends,
  sendMessage,
} from '../src/modules/social/social.service';

const USER = {
  id: 2n,
  firebaseUid: 'uid-2',
  name: 'Rohan',
  email: 'rohan@example.com',
  role: 'traveler' as const,
  countryCode: 'NP',
  language: 'en' as const,
  nickname: 'rohan',
  leaderboardOptIn: false,
  totalXp: 10,
  levelNo: 1,
};

const FRIEND = {
  id: 9,
  name: 'Asha',
  displayName: 'asha',
  nickname: 'asha',
  totalXp: 240,
  levelNo: 3,
};

function request(body: Record<string, unknown> = {}, params: Record<string, string> = {}) {
  return { user: USER, body, params, query: {} } as unknown as Request;
}

async function invoke(handler: RequestHandler, req: Request) {
  const res = {
    json: vi.fn(),
    status: vi.fn().mockReturnThis(),
    send: vi.fn(),
  } as unknown as Response;
  const next = vi.fn();
  handler(req, res, next);
  await vi.waitFor(() => expect(res.json).toHaveBeenCalled());
  expect(next).not.toHaveBeenCalled();
  return (res.json as ReturnType<typeof vi.fn>).mock.calls[0]?.[0] as Record<string, unknown>;
}

beforeEach(() => {
  vi.resetAllMocks();
});

describe('social endpoint response aliases', () => {
  it('GET /friends exposes both the envelope and flat friends/requests', async () => {
    vi.mocked(listFriends).mockResolvedValue({ friends: [FRIEND], requests: [] });
    const body = await invoke(friends, request());

    expect(listFriends).toHaveBeenCalledWith(2n);
    expect(body.data).toEqual({ friends: [FRIEND], requests: [] });
    expect(body.friends).toEqual([FRIEND]);
    expect(body.requests).toEqual([]);
  });

  it('POST /friends/requests returns accepted plus friend at the root', async () => {
    vi.mocked(addFriend).mockResolvedValue({ accepted: true, friend: FRIEND });
    const body = await invoke(add, request({ handle: 'asha' }));

    expect(addFriend).toHaveBeenCalledWith(2n, 'asha');
    expect(body).toMatchObject({ accepted: true, friend: FRIEND });
  });

  it('POST /friends/requests/:id/accept returns the friend', async () => {
    vi.mocked(acceptFriendRequest).mockResolvedValue({ accepted: true, friend: FRIEND });
    const body = await invoke(acceptRequest, request({}, { id: '7' }));

    expect(acceptFriendRequest).toHaveBeenCalledWith(2n, 7n);
    expect(body.friend).toEqual(FRIEND);
  });

  it('GET /conversations returns friend (and otherUser) on every item', async () => {
    vi.mocked(listConversations).mockResolvedValue({
      conversations: [
        {
          id: 11,
          friend: FRIEND,
          otherUser: FRIEND,
          lastMessage: undefined,
          unreadCount: 2,
          updatedAt: new Date('2026-11-25T10:00:00.000Z'),
        },
      ],
    });
    const body = await invoke(conversations, request());

    const items = body.conversations as Array<Record<string, unknown>>;
    expect(items[0]?.friend).toEqual(FRIEND);
    expect(items[0]?.otherUser).toEqual(FRIEND);
    expect(items[0]?.unreadCount).toBe(2);
  });

  it('POST /conversations accepts friendId and returns { conversation: { friend } }', async () => {
    vi.mocked(createConversation).mockResolvedValue({
      conversation: { id: 11, friend: FRIEND, otherUser: FRIEND },
    });
    const body = await invoke(startConversation, request({ friendId: 9 }));

    expect(createConversation).toHaveBeenCalledWith(2n, 9n);
    const conversation = (body.data as { conversation: Record<string, unknown> }).conversation;
    expect(conversation.id).toBe(11);
    expect(conversation.friend).toEqual(FRIEND);
  });

  it('POST /conversations/:id/messages returns the message under message', async () => {
    const created = {
      id: 40,
      conversationId: 11,
      senderId: 2,
      body: 'Namaste',
      kind: 'text',
      payload: {},
      createdAt: new Date('2026-11-25T10:00:00.000Z'),
    };
    vi.mocked(sendMessage).mockResolvedValue({ message: created });
    const body = await invoke(
      postMessage,
      request({ body: 'Namaste', kind: 'text' }, { id: '11' }),
    );

    expect(sendMessage).toHaveBeenCalledWith(2n, 11n, {
      body: 'Namaste',
      kind: 'text',
    });
    expect(body.message).toEqual(created);
    expect((body.data as { message: unknown }).message).toEqual(created);
  });
});
