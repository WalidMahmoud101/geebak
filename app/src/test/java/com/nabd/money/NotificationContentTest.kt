package com.nabd.money

import android.app.Notification
import com.nabd.money.ingest.NotificationContent
import org.junit.Assert.assertEquals
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class NotificationContentTest {
    @Test
    fun emptyBigTextFallsBackToVisibleText() {
        val notification = Notification().apply {
            extras.putCharSequence(Notification.EXTRA_TITLE, "InstaPay")
            extras.putCharSequence(Notification.EXTRA_BIG_TEXT, "")
            extras.putCharSequence(Notification.EXTRA_TEXT, "You have received 1000.00 EGP from sayed2289@instapay")
        }
        assertEquals(
            NotificationContent.Candidate("InstaPay", "You have received 1000.00 EGP from sayed2289@instapay"),
            NotificationContent.candidates(notification).first(),
        )
    }
}
