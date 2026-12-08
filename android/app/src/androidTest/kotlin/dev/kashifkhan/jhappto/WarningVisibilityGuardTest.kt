package dev.kashifkhan.jhappto

import androidx.test.ext.junit.runners.AndroidJUnit4
import org.junit.After
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith

@RunWith(AndroidJUnit4::class)
class WarningVisibilityGuardTest {

    @After
    fun tearDown() {
        WarningVisibilityGuard.resetForTest()
    }

    @Test
    fun blocksOnlyWhileTheWarningIsVisible() {
        assertFalse(WarningVisibilityGuard.isBlocking(now = 1_000L))

        WarningVisibilityGuard.markVisible(now = 1_000L)
        assertTrue(WarningVisibilityGuard.isBlocking(now = 2_000L))
        assertTrue(WarningVisibilityGuard.isBlocking(now = 10_000L))

        WarningVisibilityGuard.markHidden()
        assertFalse(WarningVisibilityGuard.isBlocking(now = 11_000L))
    }

    @Test
    fun staleVisibilityStopsBlocking() {
        WarningVisibilityGuard.markVisible(now = 1_000L)

        // Older than the stale timeout means the activity likely crashed.
        assertFalse(
            WarningVisibilityGuard.isBlocking(now = 8_000L, staleMs = 5_000L),
        )
        assertFalse(WarningVisibilityGuard.isBlocking(now = 9_000L))
    }

    @Test
    fun markingVisibleAgainRefreshesTheTimestamp() {
        WarningVisibilityGuard.markVisible(now = 1_000L)
        WarningVisibilityGuard.markVisible(now = 9_000L)

        assertTrue(
            WarningVisibilityGuard.isBlocking(now = 10_000L, staleMs = 5_000L),
        )
    }
}
