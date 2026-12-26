/** Metres as short text: `234 m`, `1.2 km`, `23 km`. */
export function formatDistance(metres: number): string {
  // Round first, so that 999.6 m is not `1000 m` and 9960 m is not `10.0 km`.
  const whole = Math.round(metres)
  if (whole < 1000) return `${whole} m`
  const km = metres / 1000
  return `${km < 9.95 ? km.toFixed(1) : Math.round(km)} km`
}

/** Seconds as short text: `1 min`, `10 min`, `1 h 30 min`. */
export function formatDuration(seconds: number): string {
  const minutes = Math.max(1, Math.round(seconds / 60))
  if (minutes < 60) return `${minutes} min`
  const rest = minutes % 60
  return `${Math.floor(minutes / 60)} h${rest ? ` ${rest} min` : ''}`
}
