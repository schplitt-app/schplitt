package de.schepel.schplitt

import android.app.Activity
import android.content.Context
import android.content.pm.PackageManager
import android.os.Handler
import android.os.Looper
import android.util.Log
import org.unifiedpush.android.connector.FailedReason
import org.unifiedpush.android.connector.UnifiedPush
import org.unifiedpush.android.connector.data.PushEndpoint
import org.unifiedpush.android.connector.data.ResolvedDistributor

/**
 * Push through UnifiedPush (ADR 0008): a distributor app such as ntfy
 * holds the connection, and the server sends to its endpoint by Web Push.
 * The connector creates the Web Push keys and decrypts messages. Main
 * thread unless it says so.
 */
object PushTransport {
    const val NAME = "unifiedpush"

    /**
     * How long a message may take: [UnifiedPushReceiver] holds a broadcast,
     * which Android gives about ten seconds, as long as the connector's
     * wake lock.
     */
    const val MESSAGE_TIMEOUT_SECONDS = 9L

    private const val TAG = "SchplittPush"

    /** How long registering waits for the distributor's endpoint. */
    private const val REGISTER_TIMEOUT_MILLIS = 30_000L

    private val main = Handler(Looper.getMainLooper())

    /** The caller waiting for an endpoint, until it arrives or fails. */
    private var pending: ((Map<String, String>?, String?) -> Unit)? = null
    private var timeout: Runnable? = null

    fun start(context: Context) = Unit

    /** `distributor` if no distributor app is installed. */
    fun unavailable(context: Context): String? =
        if (UnifiedPush.getDistributors(context).isEmpty()) "distributor" else null

    /** The name of the distributor app the user chose, if any. */
    fun service(context: Context): String? {
        val distributor = UnifiedPush.getAckDistributor(context)
            ?: UnifiedPush.getSavedDistributor(context)
            ?: return null
        return try {
            val manager = context.packageManager
            manager.getApplicationLabel(manager.getApplicationInfo(distributor, 0)).toString()
        } catch (_: PackageManager.NameNotFoundException) {
            distributor
        }
    }

    /**
     * Registers with the distributor and passes its endpoint and the Web
     * Push keys to [done]. Uses the distributor chosen before, or the
     * system's default; `choose` if the user has to pick one first.
     */
    fun token(context: Context, vapidKey: String?, done: (Map<String, String>?, String?) -> Unit) {
        if (UnifiedPush.getSavedDistributor(context) == null) {
            when (val resolved = UnifiedPush.resolveDefaultDistributor(context)) {
                is ResolvedDistributor.Found ->
                    UnifiedPush.saveDistributor(context, resolved.packageName)
                ResolvedDistributor.ToSelect -> return done(null, "choose")
                ResolvedDistributor.NoneAvailable -> return done(null, "distributor")
            }
        }
        // A request still waiting loses to this one.
        finish(null, "replaced")
        pending = done
        timeout = Runnable { finish(null, "timeout") }.also {
            main.postDelayed(it, REGISTER_TIMEOUT_MILLIS)
        }
        try {
            UnifiedPush.register(context, vapid = vapidKey)
        } catch (_: UnifiedPush.VapidNotValidException) {
            finish(null, "vapid")
        }
    }

    /** Unregisters, so nothing sent to the endpoint arrives any more. */
    fun deleteToken(context: Context, done: () -> Unit) {
        finish(null, "deleted")
        // Also forgets the distributor: the next sign-in resolves it again.
        UnifiedPush.unregister(context)
        done()
    }

    /**
     * Lets the user choose a distributor: the one chosen before or the
     * system's default, else the system's own picker; with [pick], always
     * the picker. [done] says whether one was chosen.
     */
    fun chooseService(activity: Activity, pick: Boolean, done: (Boolean) -> Unit) {
        if (pick) {
            UnifiedPush.tryPickDistributor(activity, done)
        } else {
            UnifiedPush.tryUseCurrentOrDefaultDistributor(activity, done)
        }
    }

    /** A new endpoint from the distributor. Any thread. */
    fun onNewEndpoint(context: Context, endpoint: PushEndpoint) {
        val keys = endpoint.pubKeySet
        if (keys == null) {
            // The connector creates keys for every registration; without
            // them the server cannot encrypt (ADR 0008).
            Log.w(TAG, "The distributor sent an endpoint without keys")
            main.post { finish(null, "keys") }
            return
        }
        val token = mapOf(
            "token" to endpoint.url,
            "p256dh" to keys.pubKey,
            "auth" to keys.auth,
        )
        main.post {
            if (pending != null) {
                finish(token, null)
            } else {
                PushBridge.deliverToken(context, token)
            }
        }
    }

    /** The distributor refused the registration. Any thread. */
    fun onRegistrationFailed(reason: FailedReason) {
        Log.w(TAG, "Registering with the distributor failed: $reason")
        main.post { finish(null, reason.name.lowercase()) }
    }

    /**
     * The distributor dropped the registration, e.g. because it was
     * uninstalled. Any thread. The server deletes the device once the
     * endpoint answers 404 or 410 (ADR 0008); the app registers again
     * after its next sync.
     */
    fun onUnregistered() {
        Log.i(TAG, "The distributor dropped the registration")
        main.post {
            if (pending != null) {
                finish(null, "unregistered")
            } else {
                PushBridge.deliverUnregistered()
            }
        }
    }

    private fun finish(token: Map<String, String>?, error: String?) {
        timeout?.let(main::removeCallbacks)
        timeout = null
        val done = pending ?: return
        pending = null
        done(token, error)
    }
}
