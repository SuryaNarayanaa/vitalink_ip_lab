import { createMetricsServer } from './utils/metrics'
import app from "./app";
import { config } from "./config";
import connectDB from "./config/db";
import mongoose from "mongoose";
import { Server } from "http";
import logger from './utils/logger'
import { checkRedisStartup } from '@alias/config/redis'
import { initializeFirebaseMessaging } from '@alias/config/firebase.config'
import { startNotificationDeliveryWorker, stopNotificationDeliveryWorker } from '@alias/jobs/notification-delivery.worker'
import { startNotificationDeliveryRecovery, stopNotificationDeliveryRecovery } from '@alias/jobs/notification-delivery.recovery'
import { closeNotificationDeliveryQueue } from '@alias/jobs/notification-delivery.queue'

let server: Server | null = null;
let metrics: Server | undefined
let shuttingDown = false;

async function shutdown(signal: string) {
  if (shuttingDown) return;
  shuttingDown = true;

  logger.info(`${signal} received. Shutting down gracefully.`);

  try {
    metrics?.close()
    stopNotificationDeliveryRecovery()
    await stopNotificationDeliveryWorker()
    await closeNotificationDeliveryQueue()

    await new Promise<void>((resolve, reject) => {
      if (!server) {
        resolve();
        return;
      }

      server.close((error) => {
        if (error) {
          reject(error);
          return;
        }
        resolve();
      });
    });

    if (mongoose.connection.readyState !== 0) {
      await mongoose.connection.close();
    }

    logger.info('Shutdown complete.');
    process.exit(0);
  } catch (error) {
    logger.error(`Shutdown failed: ${(error as Error).message}`);
    process.exit(1);
  }
}

async function startServer() {
  const PORT = config.port;

  try {
    await checkRedisStartup()
    initializeFirebaseMessaging()
    await connectDB();
    await import('@alias/jobs/dosage.scheduler')
    startNotificationDeliveryWorker()
    startNotificationDeliveryRecovery()
    if (process.env.METRICS_ENABLED === 'true') {
      if (PORT === 8080) throw new Error('Port 8080 is reserved for the metrics sidecar')
      metrics = createMetricsServer().listen(8080, '127.0.0.1')
    }
    server = app.listen(PORT, () => {
      logger.info(`Server is running on port ${PORT}`);
    });
  }
  catch (err) {
    logger.error(`Error: ${(err as Error).message}`);
    process.exit(1);
  }
}

process.on('SIGINT', () => {
  void shutdown('SIGINT');
});

process.on('SIGTERM', () => {
  void shutdown('SIGTERM');
});

startServer();
