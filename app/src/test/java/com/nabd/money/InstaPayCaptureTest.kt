package com.nabd.money

import androidx.test.core.app.ApplicationProvider
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.nabd.money.agents.RawMessage
import com.nabd.money.data.Direction
import com.nabd.money.data.TxnSource
import kotlinx.coroutines.runBlocking
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.annotation.Config

@RunWith(AndroidJUnit4::class)
@Config(sdk = [34])
class InstaPayCaptureTest {
    @Test
    fun recordsInstaPayAlertWithoutBankSms() = runBlocking {
        val app = ApplicationProvider.getApplicationContext<NabdApp>()
        app.startupJob?.join()
        val timestamp = System.currentTimeMillis()
        val notification = RawMessage(
            channel = TxnSource.NOTIFICATION,
            sender = "com.egyptianbanks.instapay",
            appLabel = "InstaPay",
            title = "InstaPay",
            text = "You have received 1000.00 EGP from sayed2289@instapay",
            timestamp = timestamp,
        )

        val captured = app.engine.ingest(notification, notify = false)
        assertNotNull(captured)
        assertEquals("instapay", captured!!.agentId)
        assertEquals(TxnSource.NOTIFICATION, captured.source)
        assertEquals(Direction.IN, captured.direction)
        assertEquals(1000.0, captured.amount, 0.001)
        assertEquals(1, app.db.dao().allTxnsOnce().size)

        // Replaying an active notification after listener reconnect must not add it twice.
        assertNull(app.engine.ingest(notification, notify = false))
        assertEquals(1, app.db.dao().allTxnsOnce().size)
    }
}
