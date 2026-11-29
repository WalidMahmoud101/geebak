package com.nabd.money

import androidx.test.core.app.ApplicationProvider
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.nabd.money.agents.RawMessage
import com.nabd.money.data.Direction
import com.nabd.money.data.TxnSource
import kotlinx.coroutines.flow.first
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
    fun paymentRequestsNotifyButDoNotMoveMoneyUntilItArrives() = runBlocking {
        val app = ApplicationProvider.getApplicationContext<NabdApp>()
        app.startupJob?.join()
        val timestamp = System.currentTimeMillis()
        val sent = RawMessage(TxnSource.NOTIFICATION, "com.egyptianbanks.instapay", "InstaPay", "InstaPay",
            "Your collect request for 1000.00 EGP has been sent to sayed2289@instapay", timestamp)
        val receivedRequest = sent.copy(text = "You have received a payment request for 500.00 EGP from someone@instapay", timestamp = timestamp + 1)

        assertEquals(true, app.engine.captureInstaPayRequest(sent, notify = false))
        assertNull(app.engine.ingest(sent, notify = false))
        assertEquals(true, app.engine.captureInstaPayRequest(receivedRequest, notify = false))
        assertNull(app.engine.ingest(receivedRequest, notify = false))
        assertEquals(0, app.db.dao().allTxnsOnce().size)
        assertEquals(true, app.engine.captureInstaPayRequest(receivedRequest, notify = false))
        assertEquals(setOf("طلب تحصيل أرسلته عبر InstaPay", "طلب دفع وصلك عبر InstaPay"),
            app.db.dao().insightsOnce().map { it.title }.toSet())

        val dao = app.db.dao()
        dao.markInsightsRead()
        val savedRequests = dao.instaPayRequests().first()
        assertEquals(2, savedRequests.size)
        assertEquals(true, savedRequests.all { it.read })

        val paid = sent.copy(text = "You have received 1000.00 EGP from sayed2289@instapay", timestamp = timestamp + 2)
        assertEquals(false, app.engine.captureInstaPayRequest(paid, notify = false))
        assertEquals(Direction.IN, app.engine.ingest(paid, notify = false)?.direction)
        assertEquals(1, app.db.dao().allTxnsOnce().size)

        val paidWithRequestTitle = paid.copy(title = "Payment request", timestamp = timestamp + 3)
        assertEquals(false, app.engine.captureInstaPayRequest(paidWithRequestTitle, notify = false))

        val laterPaidRequest = sent.copy(text = "Your collect request for 750.00 EGP has been paid", timestamp = timestamp + 4)
        assertEquals(false, app.engine.captureInstaPayRequest(laterPaidRequest, notify = false))
        assertEquals(Direction.IN, app.engine.ingest(laterPaidRequest, notify = false)?.direction)
        assertEquals(2, app.db.dao().allTxnsOnce().size)
    }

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
