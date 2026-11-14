import { app } from './app';
import { env } from './config/env';
import { prisma } from './db/prisma';
import { logger } from './common/utils/logger';
import { startScheduler } from './jobs/scheduler';

const stopScheduler = env.NODE_ENV === 'test' ? () => {} : startScheduler();

const server = app.listen(env.PORT, () => {
  logger.info({ port: env.PORT }, 'Nepal Heritage API is listening');
});

async function shutdown(signal: string) {
  logger.info({ signal }, 'Shutting down');
  stopScheduler();
  server.close(async () => {
    await prisma.$disconnect();
    process.exit(0);
  });

  // Do not hang forever if a connection refuses to close.
  setTimeout(() => process.exit(1), 10_000).unref();
}

process.on('SIGTERM', () => void shutdown('SIGTERM'));
process.on('SIGINT', () => void shutdown('SIGINT'));

process.on('unhandledRejection', (reason) => {
  logger.error({ err: reason }, 'Unhandled promise rejection');
});
