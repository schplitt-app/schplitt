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
 * Without such an app, a distributor inside this one can use the device's
 * Google services, but only once the user agreed ([useGoogle]).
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

    /**
     * `distributor` if no distributor app is installed and the user did
     * not choose the Google services.
     */
    fun unavailable(context: Context): String? =
        if (apps(context).isEmpty() && !usesGoogle(context)) "distributor" else null

    /**
     * `used` once the user chose the Google services, `offered` if the
     * device has them, else `null`.
     */
    fun google(context: Context): String? = when {
        usesGoogle(context) -> "used"
        // The connector lists this app only on devices with Google services.
        context.packageName in UnifiedPush.getDistributors(context) -> "offered"
        else -> null
    }

    /** Receives through the Google services from now on: the user agreed. */
    fun useGoogle(context: Context) = use(context, context.packageName)

    /**
     * The distributor apps to choose from, each with `id`, `name` and
     * whether it is `chosen`.
     */
    fun services(context: Context): List<Map<String, Any>> {
        val chosen = UnifiedPush.getSavedDistributor(context)
        return apps(context).map {
            mapOf("id" to it, "name" to label(context, it), "chosen" to (it == chosen))
        }
    }

    /**
     * Receives through the distributor app [id] from now on; does nothing
     * if it is not installed any more.
     */
    fun useService(context: Context, id: String) {
        if (id in apps(context)) use(context, id)
    }

    /** Also unregisters from the distributor used before. */
    private fun use(context: Context, distributor: String) {
        // The one used before will not answer any more.
        finish(null, "replaced")
        UnifiedPush.saveDistributor(context, distributor)
    }

    private fun usesGoogle(context: Context): Boolean =
        UnifiedPush.getSavedDistributor(context) == context.packageName

    /**
     * The distributor apps on the device, without the distributor inside
     * this app. The connector would choose that one by itself if it is the
     * only one; nothing here lets it, as that takes the user's consent.
     */
    private fun apps(context: Context): List<String> =
        UnifiedPush.getDistributors(context) - context.packageName

    /** The name of the distributor app the user chose, if any. */
    fun service(context: Context): String? {
        val distributor = UnifiedPush.getAckDistributor(context)
            ?: UnifiedPush.getSavedDistributor(context)
            ?: return null
        return label(context, distributor)
    }

    private fun label(context: Context, distributor: String): String = try {
        val manager = context.packageManager
        manager.getApplicationLabel(manager.getApplicationInfo(distributor, 0)).toString()
    } catch (_: PackageManager.NameNotFoundException) {
        distributor
    }

    /**
     * Registers with the distributor and passes its endpoint and the Web
     * Push keys to [done]. Uses the distributor chosen before, or the
     * system's default; `choose` if the user has to pick one first.
     */
    fun token(context: Context, vapidKey: String?, done: (Map<String, String>?, String?) -> Unit) {
        if (UnifiedPush.getSavedDistributor(context) == null) {
            if (apps(context).isEmpty()) return done(null, "distributor")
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
     * system's default, else the system's own picker. [done] says whether
     * one was chosen.
     */
    fun chooseService(activity: Activity, done: (Boolean) -> Unit) {
        if (apps(activity).isEmpty()) {
            done(false)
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
