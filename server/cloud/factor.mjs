import {
  createCipheriv,
  createDecipheriv,
  createHmac,
  randomBytes,
} from "node:crypto";
import { Secret, TOTP } from "otpauth";

const key = (pepper) =>
  createHmac("sha256", pepper).update("baghdadia/totp/v1").digest();
function seal(uid, secret, pepper) {
  const iv = randomBytes(12),
    c = createCipheriv("aes-256-gcm", key(pepper), iv);
  c.setAAD(Buffer.from(String(uid)));
  const encrypted = Buffer.concat([c.update(secret, "ascii"), c.final()]);
  return Buffer.concat([iv, c.getAuthTag(), encrypted]).toString("base64");
}
function open(uid, encoded, pepper) {
  const b = Buffer.from(encoded, "base64");
  const d = createDecipheriv("aes-256-gcm", key(pepper), b.subarray(0, 12));
  d.setAAD(Buffer.from(String(uid)));
  d.setAuthTag(b.subarray(12, 28));
  return Buffer.concat([d.update(b.subarray(28)), d.final()]).toString("ascii");
}
export function enroll(uid, pepper) {
  const totp = new TOTP({
    issuer: "Al-Baghdadia",
    label: "Admin " + uid,
    secret: new Secret({ size: 20 }),
  });
  return {
    uri: totp.toString(),
    encrypted: seal(uid, totp.secret.base32, pepper),
  };
}
export function verifyFactor(q, row, token, check, pepper) {
  const timestamp = Date.now();
  check(
    typeof token === "string" && /^[0-9]{6}$/.test(token),
    "otpInvalid",
    401,
  );
  const delta = new TOTP({
    secret: open(row.uid, row.encrypted, pepper),
  }).validate({
    token,
    timestamp,
    window: 1,
  });
  const step = Math.floor(timestamp / 30000) + delta;
  check(delta !== null && step > Number(row.last_step), "otpInvalid", 401);
  q(
    "update second_factors set last_step=$2, pending_session=null,expires=null where uid=$1",
    row.uid,
    step,
  );
}
