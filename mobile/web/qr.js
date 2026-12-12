// jsQR 1.4.0, Apache 2.0. The original license is at /qr-reader-license.txt.
// No image, video frame or decoded text is sent to a third party.
(() => {
  let loading;
  function load() {
    if (typeof globalThis.jsQR === "function") return Promise.resolve();
    return (loading ??= new Promise((resolve, reject) => {
      const script = document.createElement("script");
      const fail = () => {
        clearTimeout(timeout);
        script.remove();
        loading = null;
        reject(new Error("reader"));
      };
      const timeout = setTimeout(fail, 12000);
      script.src = "/qr-reader.js";
      script.onerror = fail;
      script.onload = () => {
        if (typeof globalThis.jsQR !== "function") return fail();
        clearTimeout(timeout);
        resolve();
      };
      document.head.appendChild(script);
    }));
  }

  function read(ctx, source, width, height, square, limit) {
    const w = square ? Math.min(width, height) : width;
    const h = square ? w : height;
    const scale = Math.min(1, limit / Math.max(w, h));
    const dw = Math.round(w * scale),
      dh = Math.round(h * scale);
    if (dw < 24 || dh < 24) return null;
    if (ctx.canvas.width !== dw || ctx.canvas.height !== dh) {
      ctx.canvas.width = dw;
      ctx.canvas.height = dh;
    }
    ctx.fillStyle = "white";
    ctx.fillRect(0, 0, dw, dh);
    ctx.drawImage(
      source,
      (width - w) / 2,
      (height - h) / 2,
      w,
      h,
      0,
      0,
      dw,
      dh,
    );
    const pixels = ctx.getImageData(0, 0, dw, dh);
    return (
      globalThis.jsQR(pixels.data, dw, dh, { inversionAttempts: "dontInvert" })
        ?.data ?? null
    );
  }

  function canvas() {
    return document
      .createElement("canvas")
      .getContext("2d", { willReadFrequently: true });
  }

  async function image(bytes) {
    await load();
    const url = URL.createObjectURL(new Blob([bytes]));
    try {
      const img = new Image();
      img.src = url;
      await img.decode();
      const ctx = canvas();
      return (
        read(ctx, img, img.naturalWidth, img.naturalHeight, false, 1500) ??
        read(ctx, img, img.naturalWidth, img.naturalHeight, true, 800)
      );
    } finally {
      URL.revokeObjectURL(url);
    }
  }

  function start(video, onCode, onError) {
    let active = true,
      timer,
      stream,
      frame = 0,
      errors = 0;
    let lastFrame = Date.now();
    const ctx = canvas();
    video.muted = true;
    video.playsInline = true;
    video.autoplay = true;
    video.style.objectFit = "cover";
    video.style.pointerEvents = "none";
    function stop() {
      active = false;
      clearTimeout(timer);
      stream?.getTracks().forEach((track) => track.stop());
      video.srcObject = null;
      ctx.canvas.width = 0;
    }
    function fail(kind) {
      if (!active) return;
      stop();
      onError(kind);
    }

    function scan() {
      if (!active) return;
      if (video.readyState >= 2 && video.videoWidth && !video.paused) {
        lastFrame = Date.now();
        try {
          // Alternate the visible crop with a wider shot for off-centre cards.
          const wide = ++frame % 5 === 0;
          const value = read(
            ctx,
            video,
            video.videoWidth,
            video.videoHeight,
            !wide,
            wide ? 1080 : 720,
          );
          errors = 0;
          if (value) onCode(value);
        } catch {
          if (++errors >= 4) return fail("reader");
        }
      } else if (!document.hidden && Date.now() - lastFrame > 9000) {
        return fail("camera");
      }
      if (active) timer = setTimeout(scan, 160);
    }

    (async () => {
      try {
        await load();
      } catch {
        return fail("reader");
      }
      if (!active) return;
      try {
        stream = await navigator.mediaDevices.getUserMedia({
          audio: false,
          video: {
            facingMode: { ideal: "environment" },
            width: { ideal: 1280 },
            height: { ideal: 960 },
          },
        });
        if (!active) return stop();
        video.srcObject = stream;
        await video.play();
        lastFrame = Date.now();
        scan();
      } catch (e) {
        fail(e.name === "NotAllowedError" ? "permission" : "camera");
      }
    })();
    return stop;
  }
  globalThis.schoolQr = { start, image };
})();
