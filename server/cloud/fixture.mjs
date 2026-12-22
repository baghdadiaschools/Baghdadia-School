// Local emulator only. Never deployed. Restrict to fixed test operations.
import { School as ImportSchool } from "./import.mjs";
import { installChart } from "./timetable.mjs";
export { default } from "./import.mjs";
const fixtures = [
  "update guest_sessions set expires='2000'",
  "update usage_daily set upload_bytes=62914560 where uid=?",
  "update usage_daily set upload_bytes=0 where uid=?",
  "update usage_daily set requests=30000 where uid=?",
  "update usage_daily set requests=0 where uid=?",
  "select 1 from audit where action in ('grade','attendance')",
  "update attempts set n=25",
];
export class School extends ImportSchool {
  async fetch(req) {
    if (
      new URL(req.url).pathname === "/fixture" &&
      this.env.LOCAL_FIXTURE &&
      req.headers.get("authorization") === this.env.LOCAL_FIXTURE
    ) {
      const { sql, values } = await req.json();
      if (sql === "install timetable") {
        this.ctx.storage.transactionSync(() => {
          installChart(this.sql);
          installChart(this.sql, true);
        });
        return Response.json({ ok: true });
      }
      const statement = fixtures.find((item) => item === sql);
      if (!statement) return new Response(null, { status: 400 });
      const result = this.sql.exec(statement, ...values).toArray();
      return Response.json({ rowCount: result.length });
    }
    return super.fetch(req);
  }
}
