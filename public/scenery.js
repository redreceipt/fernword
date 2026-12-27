/** Draws a forest from the level number, so there are no images to load. */
export function drawScenery(canvas, number) {
  const width = innerWidth, height = innerHeight;
  canvas.width = width * devicePixelRatio;
  canvas.height = height * devicePixelRatio;
  const context = canvas.getContext("2d");
  context.scale(devicePixelRatio, devicePixelRatio);

  const random = seeded(number + 7);
  const between = (low, high) => low + random() * (high - low);
  // Each level drifts to a new time of day.
  const hue = ((0.36 + number * 0.137) % 0.42) + 0.3;

  const sky = context.createLinearGradient(0, 0, 0, height * 0.7);
  sky.addColorStop(0, hsb(hue + 0.08, 0.5, 0.72));
  sky.addColorStop(1, hsb(hue, 0.22, 0.96));
  context.fillStyle = sky;
  context.fillRect(0, 0, width, height);

  for (let layer = 0; layer < 4; layer++) {
    const depth = layer / 3;
    const phase = between(0, 2 * Math.PI);
    const ridge = (x) => height * (0.4 + depth * 0.34
      + Math.sin((x / width) * 5 + phase) * 0.035
      + Math.sin((x / width) * 11 + phase * 2) * 0.012);

    context.fillStyle = hsb(hue, 0.3 + depth * 0.32, 0.74 - depth * 0.44);
    context.beginPath();
    context.moveTo(0, height);
    for (let x = 0; x <= width + 8; x += 8) context.lineTo(x, ridge(x));
    context.lineTo(width + 8, height);
    context.fill();

    const size = height * (0.05 + depth * 0.09);
    for (let x = 0; x < width + size; x += size * between(0.22, 0.62)) {
      const tall = size * between(0.7, 1.25);
      pine(context, x, ridge(x) + tall * 0.12, tall);
    }
  }
}

function pine(context, x, foot, height) {
  for (let tier = 0; tier < 3; tier++) {
    const top = foot - height * (1 - tier * 0.26);
    const half = height * (0.13 + tier * 0.06);
    context.beginPath();
    context.moveTo(x, top);
    context.lineTo(x + half, top + height * 0.48);
    context.lineTo(x - half, top + height * 0.48);
    context.fill();
  }
}

function hsb(hue, saturation, brightness) {
  const lightness = brightness * (1 - saturation / 2);
  const chroma = (brightness - lightness) / Math.min(lightness, 1 - lightness);
  return `hsl(${hue * 360} ${chroma * 100}% ${lightness * 100}%)`;
}

/** Mulberry32, because Math.random can't be seeded. */
function seeded(seed) {
  return () => {
    seed = (seed + 0x6d2b79f5) | 0;
    let t = Math.imul(seed ^ (seed >>> 15), 1 | seed);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}
