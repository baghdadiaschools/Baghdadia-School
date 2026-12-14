import { event } from "./guard.mjs";
// Only call server-side, with a trusted maximum cost and a stable operation ID.
// Reserve before dispatch. Never resubmit an ambiguous provider response.
export async function reserve(pool, uid, operation, cents, env = process.env) {
  const caps = ["DAILY_CENTS", "MONTHLY_CENTS", "USER_DAILY_CENTS"].map((k) =>
    Number(env[k]),
  );
  if (
    env.PAID_ENABLED !== "1" ||
    env.READ_ONLY === "1" ||
    !caps.every((c) => Number.isSafeInteger(c) && c > 0) ||
    !Number.isSafeInteger(cents) ||
    cents <= 0 ||
    !/^[a-z0-9_-]{16,100}$/i.test(operation)
  )
    return false;
  const db = await pool.connect();
  const alerts = [];
  try {
    await db.query("begin");
    await db.query("select pg_advisory_xact_lock(987329)");
    const {
      rows: [{ day, daily, monthly, personal }],
    } = await db.query(
      `with t as (select (clock_timestamp() at time zone 'UTC')::date as d)
     select d::text as day, coalesce(sum(cents) filter(where day=d),0) daily, coalesce(sum(cents),0) monthly,
     coalesce(sum(cents) filter(where day=d and uid=$1),0) personal from t left join cost_reservations on day>=date_trunc('month',d)::date group by d`,
      [uid],
    );
    const used = [daily, monthly, personal].map(Number);
    if (
      used.some((n, i) => n + cents > caps[i]) ||
      !(
        await db.query(
          "insert into cost_reservations values($1,$2,$3,$4) on conflict do nothing",
          [operation, uid, day, cents],
        )
      ).rowCount
    ) {
      await db.query("rollback");
      event("budget_block");
      return false;
    }
    for (const [i, period] of [day, day.slice(0, 7)].entries())
      for (const threshold of [50, 75, 90]) {
        if (
          (used[i] + cents) * 100 >= caps[i] * threshold &&
          (
            await db.query(
              "insert into budget_alerts(period,threshold) values($1,$2) on conflict do nothing",
              [period, threshold],
            )
          ).rowCount
        )
          alerts.push({ event: "budget", period, threshold });
      }
    await db.query("commit");
    for (const alert of alerts) console.warn(JSON.stringify(alert));
    return true;
  } catch (e) {
    await db.query("rollback");
    throw e;
  } finally {
    db.release();
  }
}
