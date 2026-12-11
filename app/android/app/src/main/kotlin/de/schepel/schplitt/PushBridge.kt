package de.schepel.schplitt

import android.Manifest
import android.app.Activity
import android.app.Notification
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.net.Uri
import android.provider.Settings
import android.util.Log
import androidx.core.app.ActivityCompat
import androidx.core.app.NotificationChannelCompat
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.lang.ref.WeakReference
import java.util.Locale
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit

/**
 * Connects the flavor's [PushTransport] with Dart through the channel
 * `de.schepel.schplitt/push` (ADR 0008), and shows the notifications Dart
 * writes. Everything here runs on the main thread unless it says so.
 */
object PushBridge {
    private const val TAG = "SchplittPush"
    private const val CHANNEL = "de.schepel.schplitt/push"
    private const val NOTIFICATION_CHANNEL = "group_activity"
    private const val EXTRA_GROUP = "de.schepel.schplitt.GROUP"
    private const val SUMMARY_TAG = "summary:"
    private const val RANG = "rang:"
    /** Notifications of one group closer together than this ring once. */
    private const val ROUND_MILLIS = 60_000L
    /**
     * A group's summary changes at most this often; Android drops updates
     * that come faster than a few a second.
     */
    private const val SUMMARY_MILLIS = 1_000L
    /** Lines of the latest notifications in a summary. */
    private const val SUMMARY_LINES = 5
    /** How long Android may take to list a notification just posted. */
    private const val FRESH_MILLIS = 5_000L
    private const val PERMISSION_REQUEST = 4711
    private const val PREFERENCES = "push"
    private const val ASKED = "permissionAsked"

    /** Lists the UnifiedPush distributors one can install (ADR 0008). */
    private const val DISTRIBUTORS_URL = "https://unifiedpush.org/users/distributors/"

    private val main = Handler(Looper.getMainLooper())

    /** When each group's summary last changed. */
    private val summarizedAt = mutableMapOf<String, Long>()

    /** Groups whose summary waits to change, as [SUMMARY_MILLIS] says. */
    private val summaryDue = mutableSetOf<String>()

    /** When each notification was posted, for [FRESH_MILLIS]. */
    private val shownAt = mutableMapOf<String, Long>()
    private var channel: MethodChannel? = null
    private var ready = false
    private val waiting = mutableListOf<(MethodChannel) -> Unit>()

    /** The group a tapped notification opens, until Dart takes it. */
    private var openGroup: String? = null
    private var permissionResult: MethodChannel.Result? = null
    private var activityRef = WeakReference<Activity>(null)

    var activity: Activity?
        get() = activityRef.get()
        set(value) {
            activityRef = WeakReference(value)
        }

    fun attach(context: Context, engine: FlutterEngine) {
        ready = false
        channel = MethodChannel(engine.dartExecutor.binaryMessenger, CHANNEL).also {
            it.setMethodCallHandler { call, result -> handle(context, call, result) }
        }
    }

    /**
     * Hands a push message to Dart, starting the engine if needed, and
     * waits until Dart has handled it, for at most [timeoutSeconds]: as
     * long as the transport keeps the app running. Called on a push
     * service's worker thread, which must not return before the
     * notification is shown.
     */
    fun deliverMessage(context: Context, data: Map<String, String>, timeoutSeconds: Long) {
        val done = CountDownLatch(1)
        // Dart fits its sync into what is left once the engine runs.
        val deadline = System.currentTimeMillis() + TimeUnit.SECONDS.toMillis(timeoutSeconds)
        main.post {
            AppEngine.obtain(context)
            whenReady { channel ->
                val arguments = mapOf(
                    "data" to data,
                    "visible" to AppEngine.visible,
                    "deadline" to deadline,
                    "locale" to Locale.getDefault().toLanguageTag(),
                )
                channel.invokeMethod("message", arguments, Countdown(done))
            }
        }
        if (!done.await(timeoutSeconds, TimeUnit.SECONDS)) {
            Log.w(TAG, "Dart did not handle a message in time")
        }
    }

    /**
     * Tells Dart about a new token (`token`, and for UnifiedPush `p256dh`
     * and `auth`), so it registers it. Any thread.
     */
    fun deliverToken(context: Context, token: Map<String, String>) {
        main.post {
            AppEngine.obtain(context)
            whenReady { it.invokeMethod("token", token) }
        }
    }

    /**
     * Tells a running app that the transport dropped its registration, so
     * it registers again. Any thread.
     */
    fun deliverUnregistered() {
        main.post {
            // Without an engine, the app registers when it starts anyway.
            if (channel != null) whenReady { it.invokeMethod("unregistered", null) }
        }
    }

    /**
     * Opens the group of a tapped notification and clears the group's
     * other notifications, the summary included, which Android would
     * otherwise leave behind once its last entry is gone.
     */
    fun openFrom(context: Context, intent: Intent?) {
        val group = intent?.getStringExtra(EXTRA_GROUP) ?: return
        intent.removeExtra(EXTRA_GROUP)
        clearGroup(context, group)
        val current = channel
        if (ready && current != null) {
            current.invokeMethod("opened", group)
        } else {
            openGroup = group
        }
    }

    fun onPermissionResult(context: Context, requestCode: Int) {
        if (requestCode != PERMISSION_REQUEST) return
        permissionResult?.success(permission(context))
        permissionResult = null
    }

    private fun whenReady(call: (MethodChannel) -> Unit) {
        val current = channel
        if (ready && current != null) call(current) else waiting += call
    }

    private fun handle(context: Context, call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "ready" -> {
                ready = true
                result.success(null)
                val current = channel ?: return
                val calls = waiting.toList()
                waiting.clear()
                calls.forEach { it(current) }
            }
            "status" -> result.success(
                mapOf(
                    "transport" to PushTransport.NAME,
                    "unavailable" to PushTransport.unavailable(context),
                    "permission" to permission(context),
                    "service" to PushTransport.service(context),
                    "services" to PushTransport.services(context),
                    "google" to PushTransport.google(context),
                ),
            )
            "token" -> PushTransport.token(context, call.argument<String>("vapidKey")) { token, error ->
                main.post {
                    if (token != null) {
                        result.success(token)
                    } else {
                        result.error("unavailable", error, null)
                    }
                }
            }
            "deleteToken" -> PushTransport.deleteToken(context) {
                main.post { result.success(null) }
            }
            "requestPermission" -> requestPermission(context, result)
            "chooseService" -> {
                val activity = activity
                if (activity == null) {
                    result.success(false)
                } else {
                    PushTransport.chooseService(activity) {
                        main.post { result.success(it) }
                    }
                }
            }
            "useService" -> {
                call.argument<String>("id")?.let { PushTransport.useService(context, it) }
                result.success(null)
            }
            "useGoogle" -> {
                PushTransport.useGoogle(context)
                result.success(null)
            }
            "openServiceHelp" -> {
                openUrl(context, DISTRIBUTORS_URL)
                result.success(null)
            }
            "openSettings" -> {
                openSettings(context)
                result.success(null)
            }
            "show" -> {
                show(context, call)
                result.success(null)
            }
            "takeOpened" -> {
                result.success(openGroup)
                openGroup = null
            }
            else -> result.notImplemented()
        }
    }

    /**
     * `granted`, `ask` while Android still asks the user, or `blocked`
     * once only the system's settings can turn notifications on.
     */
    private fun permission(context: Context): String {
        val manager = NotificationManagerCompat.from(context)
        if (manager.areNotificationsEnabled()) return "granted"
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) return "blocked"
        val asked = context.getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE)
            .getBoolean(ASKED, false)
        val activity = activity
        val rationale = activity != null &&
            ActivityCompat.shouldShowRequestPermissionRationale(
                activity,
                Manifest.permission.POST_NOTIFICATIONS,
            )
        return if (!asked || rationale) "ask" else "blocked"
    }

    private fun requestPermission(context: Context, result: MethodChannel.Result) {
        val activity = activity
        val status = permission(context)
        if (status != "ask" || activity == null || permissionResult != null ||
            Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU
        ) {
            result.success(status)
            return
        }
        context.getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE).edit()
            .putBoolean(ASKED, true).apply()
        permissionResult = result
        ActivityCompat.requestPermissions(
            activity,
            arrayOf(Manifest.permission.POST_NOTIFICATIONS),
            PERMISSION_REQUEST,
        )
    }

    private fun openSettings(context: Context) {
        val intent = Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
            .putExtra(Settings.EXTRA_APP_PACKAGE, context.packageName)
        val activity = activity
        if (activity != null) {
            activity.startActivity(intent)
        } else {
            context.startActivity(intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        }
    }

    private fun openUrl(context: Context, url: String) {
        val intent = Intent(Intent.ACTION_VIEW, Uri.parse(url))
        val activity = activity
        try {
            if (activity != null) {
                activity.startActivity(intent)
            } else {
                context.startActivity(intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
            }
        } catch (_: ActivityNotFoundException) {
            Log.w(TAG, "No app opens $url")
        }
    }

    /**
     * Shows one notification per entry (`tag`); a later one for the same
     * entry replaces it. Tapping it opens the group.
     *
     * The notifications of a group are bundled under a silent summary of
     * our own, which opens that group; Android's automatic bundle would
     * open only the app. It says how many there are, in Dart's words, and
     * lists the latest, for where Android shows only the summary (collapsed,
     * on a watch). A notification rings only if its group did not ring
     * within [ROUND_MILLIS], so a member who comes back online with twenty
     * entries rings once, not twenty times.
     */
    private fun show(context: Context, call: MethodCall) {
        val tag = call.argument<String>("tag") ?: return
        val group = call.argument<String>("groupId") ?: return
        val title = call.argument<String>("title") ?: return
        val body = call.argument<String>("body") ?: return
        val channelName = call.argument<String>("channelName") ?: return
        val summaryOne = call.argument<String>("summaryOne") ?: return
        val summaryOther = call.argument<String>("summaryOther") ?: return

        val manager = NotificationManagerCompat.from(context)
        // Creating it again only renames it, e.g. after a language change.
        manager.createNotificationChannel(
            NotificationChannelCompat.Builder(
                NOTIFICATION_CHANNEL,
                NotificationManagerCompat.IMPORTANCE_DEFAULT,
            ).setName(channelName).build(),
        )
        val open = Intent(context, MainActivity::class.java)
            .setAction(Intent.ACTION_VIEW)
            .putExtra(EXTRA_GROUP, group)
        val bundle = "group:$group"
        val summaryTag = SUMMARY_TAG + group
        fun builder(requestCode: Int) = NotificationCompat.Builder(context, NOTIFICATION_CHANNEL)
            .setSmallIcon(R.drawable.ic_notification)
            .setColor(ContextCompat.getColor(context, R.color.notification))
            .setContentTitle(title)
            .setContentText(body)
            .setContentIntent(
                PendingIntent.getActivity(
                    context,
                    requestCode,
                    open,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
                ),
            )
            .setGroup(bundle)
            .setGroupAlertBehavior(NotificationCompat.GROUP_ALERT_CHILDREN)
            .setAutoCancel(true)
        val allowed = Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU ||
            ContextCompat.checkSelfPermission(
                context,
                Manifest.permission.POST_NOTIFICATIONS,
            ) == PackageManager.PERMISSION_GRANTED
        if (!allowed) return
        val notification = builder(tag.hashCode())
            .setStyle(NotificationCompat.BigTextStyle().bigText(body))
            .setSilent(!mayRing(context, group))
            .build()
        manager.notify(tag, 1, notification)

        /**
         * The summary of what is shown of the group now, newest first, [tag]
         * with [body] counted even if Android does not list it yet; `null`
         * if nothing of the group is shown any more.
         */
        fun summary(): Notification? {
            val system = context.getSystemService(NotificationManager::class.java)
                ?: return null
            val shown = system.activeNotifications
                .filter {
                    it.notification.group == bundle &&
                        it.tag?.startsWith(SUMMARY_TAG) != true
                }
                .sortedByDescending { it.postTime }
            val lines = shown.mapNotNull {
                it.notification.extras
                    .getCharSequence(Notification.EXTRA_TEXT)
            }.toMutableList()
            if (shown.none { it.tag == tag } && isFresh(tag)) lines.add(0, body)
            val count = lines.size
            if (count == 0) return null
            val text = if (count == 1) {
                summaryOne
            } else {
                summaryOther.replace("%d", count.toString())
            }
            val style = NotificationCompat.InboxStyle().setSummaryText(text)
            lines.take(SUMMARY_LINES).forEach { style.addLine(it) }
            return builder(summaryTag.hashCode())
                .setContentText(text)
                .setStyle(style)
                .setNumber(count)
                .setGroupSummary(true)
                .setSilent(true)
                .build()
        }

        fun postSummary() {
            summaryDue.remove(group)
            summarizedAt[group] = System.currentTimeMillis()
            summary()?.let { manager.notify(summaryTag, 1, it) }
        }

        shownAt[tag] = System.currentTimeMillis()
        val since = System.currentTimeMillis() - (summarizedAt[group] ?: 0L)
        when {
            since !in 0 until SUMMARY_MILLIS -> postSummary()
            // Too soon after the last: one update a moment later counts
            // this notification and any that follow until then.
            summaryDue.add(group) -> main.postDelayed(
                { if (group in summaryDue) postSummary() },
                SUMMARY_MILLIS - since,
            )
        }
    }

    /** Whether [tag] was posted so recently that Android may not list it. */
    private fun isFresh(tag: String): Boolean {
        val now = System.currentTimeMillis()
        shownAt.entries.removeAll { now - it.value !in 0 until FRESH_MILLIS }
        return tag in shownAt
    }

    /**
     * Whether [group] may ring now, i.e. did not ring within
     * [ROUND_MILLIS]; if so, notes this ring. Kept in the preferences, as
     * Android lists a posted notification only a moment later.
     */
    @Synchronized
    private fun mayRing(context: Context, group: String): Boolean {
        val preferences = context.getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE)
        val key = RANG + group
        val now = System.currentTimeMillis()
        val last = preferences.getLong(key, 0L)
        if (now - last in 0 until ROUND_MILLIS) return false
        preferences.edit().putLong(key, now).apply()
        return true
    }

    /** Cancels the notifications of [group], its summary included. */
    private fun clearGroup(context: Context, group: String) {
        // A summary waiting to change would come back on its own.
        summaryDue.remove(group)
        summarizedAt.remove(group)
        val system = context.getSystemService(NotificationManager::class.java) ?: return
        val bundle = "group:$group"
        system.activeNotifications
            .filter { it.notification.group == bundle }
            .forEach { system.cancel(it.tag, it.id) }
    }

    /** Lets the push service's thread go once Dart answered. */
    private class Countdown(private val done: CountDownLatch) : MethodChannel.Result {
        override fun success(result: Any?) = done.countDown()

        override fun error(code: String, message: String?, details: Any?) {
            Log.w(TAG, "Dart could not handle a message: $code")
            done.countDown()
        }

        override fun notImplemented() = done.countDown()
    }
}
