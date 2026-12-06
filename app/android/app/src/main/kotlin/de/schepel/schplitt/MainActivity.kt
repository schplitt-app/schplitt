package de.schepel.schplitt

import android.content.Context
import android.content.Intent
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.FlutterShellArgs

class MainActivity : FlutterActivity() {
    // The app's engine, which outlives the activity (ADR 0008). Engines
    // from the host keep their plugins; FlutterActivity registers none.
    override fun provideFlutterEngine(context: Context): FlutterEngine =
        AppEngine.obtain(context, FlutterShellArgs.fromIntent(intent).toArray())

    override fun shouldDestroyEngineWithHost(): Boolean = false

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        PushBridge.activity = this
        // Not again when Android restores the activity or it comes back
        // from recents with the intent of the notification it began with.
        val restored = savedInstanceState != null ||
            (intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY) != 0
        if (!restored) PushBridge.openFrom(this, intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        PushBridge.openFrom(this, intent)
    }

    override fun onStart() {
        super.onStart()
        AppEngine.visible = true
    }

    override fun onStop() {
        AppEngine.visible = false
        super.onStop()
    }

    override fun onDestroy() {
        if (PushBridge.activity === this) PushBridge.activity = null
        super.onDestroy()
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        PushBridge.onPermissionResult(this, requestCode)
    }
}
