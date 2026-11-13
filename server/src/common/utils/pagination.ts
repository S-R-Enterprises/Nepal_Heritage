import type { Request } from 'express';
import { DEFAULT_PAGE_SIZE, MAX_PAGE_SIZE } from '../../config/constants';

export interface Pagination {
  page: number;
  pageSize: number;
  skip: number;
  take: number;
}

export interface PaginatedResult<T> {
  data: T[];
  page: number;
  pageSize: number;
  total: number;
}

export function parsePagination(req: Request): Pagination {
  const rawPage = Number.parseInt(String(req.query.page ?? '1'), 10);
  const rawSize = Number.parseInt(String(req.query.pageSize ?? DEFAULT_PAGE_SIZE), 10);

  const page = Number.isFinite(rawPage) && rawPage > 0 ? rawPage : 1;
  const pageSize = Number.isFinite(rawSize) && rawSize > 0
    ? Math.min(rawSize, MAX_PAGE_SIZE)
    : DEFAULT_PAGE_SIZE;

  return { page, pageSize, skip: (page - 1) * pageSize, take: pageSize };
}

export function paginated<T>(data: T[], pagination: Pagination, total: number): PaginatedResult<T> {
  return { data, page: pagination.page, pageSize: pagination.pageSize, total };
}
