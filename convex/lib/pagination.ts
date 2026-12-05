import { DEFAULT_PAGE_SIZE, MAX_PAGE_SIZE } from "./constants";
import { queryNumber } from "./validate";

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

export function parsePagination(query: Record<string, string>): Pagination {
  const rawPage = queryNumber(query.page);
  const rawSize = queryNumber(query.pageSize);
  const page = rawPage && rawPage > 0 && Number.isFinite(rawPage) ? Math.floor(rawPage) : 1;
  const pageSize =
    rawSize && rawSize > 0
      ? Math.min(Math.floor(rawSize), MAX_PAGE_SIZE)
      : DEFAULT_PAGE_SIZE;
  return { page, pageSize, skip: (page - 1) * pageSize, take: pageSize };
}

export function paginate<T>(
  rows: T[],
  pagination: Pagination,
  total = rows.length,
): PaginatedResult<T> {
  return {
    data: rows.slice(pagination.skip, pagination.skip + pagination.take),
    page: pagination.page,
    pageSize: pagination.pageSize,
    total,
  };
}

export function paginated<T>(
  data: T[],
  pagination: Pagination,
  total: number,
): PaginatedResult<T> {
  return { data, page: pagination.page, pageSize: pagination.pageSize, total };
}
