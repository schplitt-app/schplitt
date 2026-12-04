package de.schepel.schplitt

import android.app.Application

class SchplittApplication : Application() {
    override fun onCreate() {
        super.onCreate()
        // Before any push service of the flavor runs (ADR 0008).
        PushTransport.start(this)
    }
}
