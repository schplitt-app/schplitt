package de.schepel.schplitt

import android.content.Context
import android.os.Handler
import android.os.Looper
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.CompletableDeferred
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import kotlinx.coroutines.withTimeout

/**
 * Hands app actions from system assistants (ADR 0012) to Dart on the
 * channel `de.schepel.schplitt/app_actions`, in the app's only engine
 * ([AppEngine]), so they use the same session and database as the app.
 * Starts the engine if the app does not run.
 */
object AppActionsBridge {
    private const val CHANNEL = "de.schepel.schplitt/app_actions"

    /** How long an action waits for Dart; the engine may have to start. */
    private const val TIMEOUT_MILLIS = 20_000L

    private val main = Handler(Looper.getMainLooper())
    private var channel: MethodChannel? = null
    private var ready = CompletableDeferred<MethodChannel>()

    /** Called by [AppEngine] for each engine it starts. Main thread. */
    fun attach(engine: FlutterEngine) {
        ready = CompletableDeferred()
        val created = MethodChannel(engine.dartExecutor.binaryMessenger, CHANNEL)
        created.setMethodCallHandler { call, result ->
            if (call.method == "ready") {
                ready.complete(created)
                result.success(null)
            } else {
                result.notImplemented()
            }
        }
        channel = created
    }

    /**
     * Runs [method] in Dart with [arguments] and returns its answer; throws
     * [ActionFailed] with Dart's error code if it refuses.
     */
    suspend fun call(context: Context, method: String, arguments: Map<String, Any?>): Any? =
        withTimeout(TIMEOUT_MILLIS) {
            val channel = withContext(Dispatchers.Main) {
                AppEngine.obtain(context)
                ready
            }.await()
            val answer = CompletableDeferred<Any?>()
            main.post {
                channel.invokeMethod(
                    method,
                    arguments,
                    object : MethodChannel.Result {
                        override fun success(result: Any?) {
                            answer.complete(result)
                        }

                        override fun error(code: String, message: String?, details: Any?) {
                            answer.completeExceptionally(ActionFailed(code, message ?: code))
                        }

                        override fun notImplemented() {
                            answer.completeExceptionally(
                                ActionFailed("not_implemented", "$method is not available"),
                            )
                        }
                    },
                )
            }
            answer.await()
        }

    /** Dart refused the action: `not_found`, `ambiguous`, `invalid_argument`, `not_allowed`. */
    class ActionFailed(val code: String, message: String) : Exception(message)
}
