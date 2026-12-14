// Optional loopback-only fixture for test.mjs --web --qr-ui.
import { readFileSync } from "node:fs";
export async function verifyCamera(app, url, admin, pool) {
  const user = await admin("account", {
    name: "QR Test",
    school_id: "00000",
    role: "teacher",
    code: "test_QR-1234567890xy",
  });
  const card = readFileSync("../mobile/build/qr-fixture.png").toString(
    "base64",
  );
  const html = readFileSync("../mobile/build/web/index.html", "utf8");
  const fixture = `
    window.qrTestCard = "${card}";
    window.qrTestStopped = false;
    window.qrTestCamera = async () => {
      const picture = new Image();
      picture.src = 'data:image/png;base64,' + window.qrTestCard;
      await picture.decode();
      const canvas = document.createElement('canvas');
      canvas.width=1280;
      canvas.height=960;
      const ctx=canvas.getContext('2d');
      ctx.fillStyle='#333';
      ctx.fillRect(0,0,1280,960);
      ctx.translate(640,480);
      ctx.rotate(.19);
      ctx.drawImage(picture,-200,-264,400,528);
      Object.defineProperty(navigator.mediaDevices,'getUserMedia',{value:async () => {
        const stream=canvas.captureStream(10);
        const track=stream.getVideoTracks()[0];
        const original=track.stop.bind(track);
        const loop=setInterval(()=>ctx.drawImage(picture,-200,-264,400,528),100);
        track.stop=()=>{original(); clearInterval(loop);window.qrTestStopped=track.readyState==='ended';};
        return stream;
      }});
    };
    (async () => {
      await window.qrTestCamera();
      const image=Uint8Array.from(atob(window.qrTestCard),s=>s.charCodeAt(0));
      const data=await schoolQr.image(image);
      if(data!=="test_QR-1234567890xy") throw Error('Image test failed');
      const script=document.createElement("script");
      script.src="/flutter_bootstrap.js";
      document.head.appendChild(script);
      const notify=setInterval(async()=>{
        if(window.qrTestStopped){
          clearInterval(notify);
          await fetch('/qr-fixture-stopped',{cache:'no-store'});
        }
      },150);
    })();`;
  let stopped = false;
  app.get("/qr-fixture.html", (_, res) =>
    res
      .type("html")
      .send(html.replace("flutter_bootstrap.js", "qr-fixture.js")),
  );
  app.get("/qr-fixture.js", (_, res) => res.type("js").send(fixture));
  app.get("/qr-fixture-stopped", (_, res) => {
    stopped = true;
    res.sendStatus(204);
  });
  console.log(
    "Open the local test page and choose Scan QR code",
    url + "/qr-fixture.html",
  );
  for (let i = 0; i < 240; i++) {
    await new Promise((resolve) => setTimeout(resolve, 500));
    if (
      stopped &&
      (await pool.query("select 1 from sessions where uid=$1", [user.id]))
        .rowCount
    ) {
      console.log(
        "PASS saved image, simulated camera, release and authentication with PostgreSQL",
      );
      await new Promise((resolve) => setTimeout(resolve, 5000));
      await admin("delete", { id: user.id, confirm: true });
      return;
    }
  }
  throw Error("Timed out waiting for browser scan");
}
