/**
 * Minimal Node globals used by Convex HTTP actions and payment config.
 *
 * Convex supplies `process.env` at runtime; this keeps the project
 * type-checkable without pulling in the full `@types/node` package.
 */
declare const process: {
  env: Record<string, string | undefined>;
};

declare module "*.json" {
  const value: unknown;
  export default value;
}
