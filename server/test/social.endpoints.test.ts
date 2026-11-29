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
  declineRequest,
  friends,
  postMessage,
  readConversation,
  remove,
  startConversation,
} from '../src/modules/social/social.controller';
import {
  acceptFriendRequest,
  addFriend,
  createConversation,
  declineFriendRequest,
  listConversations,
  listFriends,
  markRead,
  removeFriend,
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
  username: 'rohan',
  leaderboardOptIn: false,
  totalXp: 10,
  levelNo: 1,
};

const FRIEND = {
  id: 9,
  name: 'Asha',
  displayName: 'asha',
  nickname: 'asha',
  username: 'asha',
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
  it('GET /friends returns the exact flat friends/requests contract', async () => {
    vi.mocked(listFriends).mockResolvedValue({ friends: [FRIEND], requests: [] });
    const body = await invoke(friends, request());

    expect(listFriends).toHaveBeenCalledWith(2n);
    expect(body).toEqual({ friends: [FRIEND], requests: [] });
    expect(body).not.toHaveProperty('data');
  });

  it('POST /friends/requests returns a request object, or the accepted friend', async () => {
    vi.mocked(addFriend).mockResolvedValue({
      accepted: false,
      request: { id: 7, direction: 'outgoing', status: 'pending', user: FRIEND },
    });
    const pending = await invoke(add, request({ userId: 9 }));

    expect(addFriend).toHaveBeenCalledWith(2n, { userId: 9 });
    expect(pending).toMatchObject({ request: { id: 7, direction: 'outgoing', user: FRIEND } });
    expect(pending).not.toHaveProperty('data');

    vi.mocked(addFriend).mockResolvedValue({ accepted: true, friend: FRIEND });
    const accepted = await invoke(add, request({ userId: 9 }));
    expect(accepted).toMatchObject({ accepted: true, friend: FRIEND });
  });

  it('POST /friends/requests/:id/accept returns the friend', async () => {
    vi.mocked(acceptFriendRequest).mockResolvedValue({ accepted: true, friend: FRIEND });
    const body = await invoke(acceptRequest, request({}, { id: '7' }));

    expect(acceptFriendRequest).toHaveBeenCalledWith(2n, 7n);
    expect(body.friend).toEqual(FRIEND);
  });

  it('GET /conversations returns the exact flat conversation contract', async () => {
    vi.mocked(listConversations).mockResolvedValue({
      conversations: [
        {
          id: 11,
          friend: FRIEND,
          lastMessage: null,
          unreadCount: 2,
          updatedAt: new Date('2026-11-25T10:00:00.000Z'),
        },
      ],
    });
    const body = await invoke(conversations, request());

    const items = body.conversations as Array<Record<string, unknown>>;
    expect(items[0]?.friend).toEqual(FRIEND);
    expect(items[0]?.lastMessage).toBeNull();
    expect(items[0]).not.toHaveProperty('otherUser');
    expect(body).not.toHaveProperty('data');
  });

  it('POST /conversations accepts friendId and returns { conversation: { friend } }', async () => {
    vi.mocked(createConversation).mockResolvedValue({
      conversation: { id: 11, friend: FRIEND },
    });
    const body = await invoke(startConversation, request({ friendId: 9 }));

    expect(createConversation).toHaveBeenCalledWith(2n, 9n);
    expect(body).toEqual({ conversation: { id: 11, friend: FRIEND } });
    expect(body).not.toHaveProperty('data');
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
    expect(body).toEqual({ message: created });
    expect(body).not.toHaveProperty('data');
  });

  it('returns { ok: true } for decline, remove and read', async () => {
    vi.mocked(declineFriendRequest).mockResolvedValue({ ok: true });
    vi.mocked(removeFriend).mockResolvedValue(undefined);
    vi.mocked(markRead).mockResolvedValue({ ok: true });

    expect(await invoke(declineRequest, request({}, { id: '7' }))).toEqual({ ok: true });
    expect(await invoke(remove, request({}, { id: '9' }))).toEqual({ ok: true });
    expect(await invoke(readConversation, request({}, { id: '11' }))).toEqual({ ok: true });
    expect(declineFriendRequest).toHaveBeenCalledWith(2n, 7n);
    expect(removeFriend).toHaveBeenCalledWith(2n, 9n);
    expect(markRead).toHaveBeenCalledWith(2n, 11n);
  });
});
