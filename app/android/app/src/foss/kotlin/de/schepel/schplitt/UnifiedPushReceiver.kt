package de.schepel.schplitt

import android.content.Context
import android.content.Intent
import android.util.Log
import org.json.JSONException
import org.json.JSONObject
import org.unifiedpush.android.connector.FailedReason
import org.unifiedpush.android.connector.MessagingReceiver
import org.unifiedpush.android.connector.data.PushEndpoint
import org.unifiedpush.android.connector.data.PushMessage
import java.util.concurrent.Executors

/**
 * Receives UnifiedPush events from the distributor (ADR 0008). The
 * connector's own receiver hands the first event after a cold start to
 * its `PushService` on the main thread, where waiting for Dart would block
 * the app; this one handles every event on a worker thread, and the
 * broadcast lasts until Dart has shown the notification.
 */
class UnifiedPushReceiver : MessagingReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val pending = goAsync()
        executor.execute {
            try {
                super.onReceive(context, intent)
            } finally {
                pending.finish()
            }
        }
    }

    override fun onNewEndpoint(context: Context, endpoint: PushEndpoint, instance: String) {
        PushTransport.onNewEndpoint(context.applicationContext, endpoint)
    }

    override fun onRegistrationFailed(context: Context, reason: FailedReason, instance: String) {
        PushTransport.onRegistrationFailed(reason)
    }

    override fun onUnregistered(context: Context, instance: String) {
        PushTransport.onUnregistered()
    }

    override fun onMessage(context: Context, message: PushMessage, instance: String) {
        // The server always encrypts (ADR 0008): plain text comes from
        // someone else, such as the distributor.
        if (!message.decrypted) {
            Log.w(TAG, "Dropped a message that was not encrypted")
            return
        }
        val data = try {
            val json = JSONObject(message.content.toString(Charsets.UTF_8))
            json.keys().asSequence().associateWith { json.getString(it) }
        } catch (_: JSONException) {
            Log.w(TAG, "Dropped a message that is not a JSON object")
            return
        }
        PushBridge.deliverMessage(
            context.applicationContext,
            data,
            PushTransport.MESSAGE_TIMEOUT_SECONDS,
        )
    }

    private companion object {
        const val TAG = "SchplittPush"

        /** One at a time, in the order they arrive. */
        val executor = Executors.newSingleThreadExecutor()
    }
}
