package de.schepel.schplitt

import android.content.Context
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor

/**
 * The app's only Flutter engine (ADR 0008). The activity attaches to it and
 * leaves it running; a push message for an app without a window starts it
 * on its own. So one Dart isolate owns the session and the database.
 */
object AppEngine {
    private var engine: FlutterEngine? = null

    /** Whether the app's window is on screen. */
    @Volatile
    var visible = false

    /** The engine, started if it does not run yet. Main thread only. */
    fun obtain(context: Context, shellArgs: Array<String> = emptyArray()): FlutterEngine {
        engine?.let { return it }
        val app = context.applicationContext
        val started = FlutterEngine(app, shellArgs)
        PushBridge.attach(app, started)
        started.dartExecutor.executeDartEntrypoint(
            DartExecutor.DartEntrypoint.createDefault(),
        )
        engine = started
        return started
    }
}
