// Temporary release entry point for the configured Al-Baghdadia school.
// Redeploy the normal worker after verifying the publication.
import { School as API } from "./worker.mjs";
import { installChart } from "./timetable.mjs";
export { default } from "./worker.mjs";

export class School extends API {
  constructor(ctx, env) {
    super(ctx, env);
    if (!this.sql.exec("select id from school_config").toArray().length) return;
    ctx.storage.transactionSync(() => {
      installChart(this.sql);
      installChart(this.sql, true);
    });
  }
}
