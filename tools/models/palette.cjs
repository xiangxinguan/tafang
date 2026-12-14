function blend(a, b, amount) {
  const from = Number.parseInt(a, 16), to = Number.parseInt(b, 16);
  return [16, 8, 0].map(shift => {
    const channel = from >> shift & 255, end = to >> shift & 255;
    return Math.round(channel + (end - channel) * amount).toString(16).padStart(2, "0");
  }).join("");
}

function shaded(low, high) {
  return ([x, y, z]) => blend(low, high, Math.max(0, Math.min(1, 0.42 + y * 0.36 + z * 0.18 - x * 0.08)));
}

module.exports = {blend, shaded};
