package de.schepel.schplitt

import android.app.Activity
import android.content.Context
import com.google.android.gms.common.ConnectionResult
import com.google.android.gms.common.GoogleApiAvailabilityLight
import com.google.firebase.FirebaseApp
import com.google.firebase.FirebaseOptions
import com.google.firebase.messaging.FirebaseMessaging

/**
 * Push through FCM (ADR 0008). The build's Firebase project comes from
 * `schplitt.firebaseConfig`; Firebase's own start-up provider is removed,
 * so the app starts it here.
 */
object PushTransport {
    const val NAME = "fcm"

    /** FCM gives about 20 seconds before Android may stop the app. */
    const val MESSAGE_TIMEOUT_SECONDS = 19L

    fun start(context: Context) {
        if (BuildConfig.FIREBASE_APP_ID.isEmpty()) return
        if (FirebaseApp.getApps(context).isNotEmpty()) return
        val options = FirebaseOptions.Builder()
            .setApplicationId(BuildConfig.FIREBASE_APP_ID)
            .setApiKey(BuildConfig.FIREBASE_API_KEY)
            .setProjectId(BuildConfig.FIREBASE_PROJECT_ID)
            .setGcmSenderId(BuildConfig.FIREBASE_SENDER_ID)
            .build()
        FirebaseApp.initializeApp(context, options)
    }

    /** Why this device cannot receive pushes: `build` or `services`. */
    fun unavailable(context: Context): String? = when {
        BuildConfig.FIREBASE_APP_ID.isEmpty() -> "build"
        GoogleApiAvailabilityLight.getInstance()
            .isGooglePlayServicesAvailable(context) != ConnectionResult.SUCCESS -> "services"
        else -> null
    }

    /** Makes the token invalid; calls [done] on any thread. */
    fun deleteToken(context: Context, done: () -> Unit) {
        if (FirebaseApp.getApps(context).isEmpty()) {
            done()
            return
        }
        FirebaseMessaging.getInstance().deleteToken().addOnCompleteListener { done() }
    }

    /** Only a choice in the `foss` flavor. */
    fun google(context: Context): String? = null

    /** Only a choice in the `foss` flavor. */
    fun useGoogle(context: Context) = Unit

    /** FCM has no push service to choose. */
    fun service(context: Context): String? = null

    /** FCM has no push service to choose. */
    fun services(context: Context): List<Map<String, Any>> = emptyList()

    /** FCM has no push service to choose. */
    fun useService(context: Context, id: String) = Unit

    /** FCM has no push service to choose. */
    fun chooseService(activity: Activity, done: (Boolean) -> Unit) = done(false)

    /**
     * Fetches the token as `token`; calls [done] on any thread. FCM needs
     * no VAPID key.
     */
    fun token(context: Context, vapidKey: String?, done: (Map<String, String>?, String?) -> Unit) {
        val reason = unavailable(context)
        if (reason != null) {
            done(null, reason)
            return
        }
        FirebaseMessaging.getInstance().token.addOnCompleteListener { task ->
            if (task.isSuccessful) {
                done(mapOf("token" to task.result), null)
            } else {
                done(null, task.exception?.javaClass?.simpleName ?: "failed")
            }
        }
    }
}
