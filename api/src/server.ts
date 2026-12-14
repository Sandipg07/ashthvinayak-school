import { app } from './app.js';
import { config } from './config.js';
import { closePool } from './db.js';

const server = app.listen(config.port, () => {
  console.log(`EduNexa API listening on port ${config.port}`);
});

async function shutdown(signal: string) {
  console.log(`Received ${signal}; closing API.`);
  server.close(async () => {
    await closePool();
    process.exit(0);
  });
  setTimeout(() => process.exit(1), 10_000).unref();
}

process.on('SIGINT', () => void shutdown('SIGINT'));
process.on('SIGTERM', () => void shutdown('SIGTERM'));
