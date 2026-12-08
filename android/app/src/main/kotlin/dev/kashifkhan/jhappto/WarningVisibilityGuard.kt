package dev.kashifkhan.jhappto

/**
 * Prevents the accessibility service from re-intercepting the guarded app while
 * the warning screen is already visible. Opening the warning changes the
 * foreground window, which can emit another event for the same package and
 * re-launch the activity in a loop.
 *
 * Both classes live in the same process, so an in-memory guard is sufficient.
 * A stale timeout covers the case where the activity crashed before onStop.
 */
object WarningVisibilityGuard {
    private const val STALE_MS = 5 * 60 * 1000L

    @Volatile
    private var visible = false

    @Volatile
    private var visibleSince = 0L

    fun markVisible(now: Long = System.currentTimeMillis()) {
        visible = true
        visibleSince = now
    }

    fun markHidden() {
        visible = false
    }

    fun isBlocking(
        now: Long = System.currentTimeMillis(),
        staleMs: Long = STALE_MS,
    ): Boolean {
        if (!visible) return false
        if (now - visibleSince < staleMs) return true
        visible = false
        return false
    }

    fun resetForTest() {
        visible = false
        visibleSince = 0L
    }
}
