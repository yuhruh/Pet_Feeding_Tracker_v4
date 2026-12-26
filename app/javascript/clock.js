// Time zones as this device sees them.

export const deviceZone = () => Intl.DateTimeFormat().resolvedOptions().timeZone

// Whether two time zones show the same time now (Taipei and Manila do). A zone this
// browser doesn't know counts as the same: there's nothing sensible to say about it.
export function sameClock(one, other) {
  try {
    const now = new Date()
    const clock = (timeZone) => now.toLocaleString("en-US", { timeZone })
    return clock(one) === clock(other)
  } catch {
    return true
  }
}
