import pg from 'pg';

const { Pool } = pg;

export const pool = new Pool({
  connectionString: process.env.DATABASE_URL,
  max: 10,
  idleTimeoutMillis: 30_000,
  connectionTimeoutMillis: 5_000,
  ssl: process.env.DATABASE_URL ? { rejectUnauthorized: true } : undefined,
  application_name: 'edunexa-api',
});

export type TenantDb = {
  query: <Row extends pg.QueryResultRow = pg.QueryResultRow>(
    text: string,
    values?: unknown[],
  ) => Promise<pg.QueryResult<Row>>;
};

export async function withTenantDb<T>(
  schoolId: string,
  operation: (db: TenantDb) => Promise<T>,
): Promise<T> {
  if (!process.env.DATABASE_URL) {
    throw new Error('DATABASE_NOT_CONFIGURED');
  }

  const client = await pool.connect();
  const db: TenantDb = {
    query: (text, values) => client.query(text, values),
  };

  try {
    await client.query('BEGIN');
    await client.query(
      "SELECT set_config('app.current_school_id', $1, true)",
      [schoolId],
    );
    const result = await operation(db);
    await client.query('COMMIT');
    return result;
  } catch (error) {
    await client.query('ROLLBACK');
    throw error;
  } finally {
    client.release();
  }
}

export async function closePool(): Promise<void> {
  await pool.end();
}
