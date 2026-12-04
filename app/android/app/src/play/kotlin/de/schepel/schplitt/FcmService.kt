package de.schepel.schplitt

import com.google.firebase.messaging.FirebaseMessagingService
import com.google.firebase.messaging.RemoteMessage

/** Receives FCM's data messages and tokens and passes them to Dart. */
class FcmService : FirebaseMessagingService() {
    override fun onNewToken(token: String) {
        PushBridge.deliverToken(applicationContext, mapOf("token" to token))
    }

    override fun onMessageReceived(message: RemoteMessage) {
        PushBridge.deliverMessage(
            applicationContext,
            message.data,
            PushTransport.MESSAGE_TIMEOUT_SECONDS,
        )
    }
}
